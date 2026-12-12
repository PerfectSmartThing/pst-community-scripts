import asyncio
import io
import logging
import os
import sys
import time
from contextlib import asynccontextmanager
from typing import Optional

import librosa
import numpy as np
import soundfile as sf
from fastapi import FastAPI, File, HTTPException, UploadFile

from wyoming.asr import (
    Transcribe,
    Transcript,
    TranscriptStart,
    TranscriptChunk,
    TranscriptStop,
)
from wyoming.audio import AudioChunk, AudioStart, AudioStop
from wyoming.event import Event
from wyoming.info import (
    AsrModel,
    AsrProgram,
    Attribution,
    Describe,
    Info,
)
from wyoming.server import AsyncEventHandler, AsyncServer


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

BASE_DIR = "/opt/openthai"
MODEL_DIR = f"{BASE_DIR}/OpenThai2.1-ASR-Edge/onnx"

THREADS = int(os.getenv("STT_THREADS", "2"))
HEAD = os.getenv("STT_HEAD", "tdt")
MAX_AUDIO_SECONDS = int(os.getenv("STT_MAX_AUDIO_SECONDS", "300"))

API_HOST = os.getenv("API_HOST", "0.0.0.0")
API_PORT = int(os.getenv("API_PORT", "8000"))

WYOMING_URI = os.getenv("WYOMING_URI", "tcp://0.0.0.0:10300")

TARGET_SAMPLE_RATE = 16000

sys.path.insert(0, MODEL_DIR)
from edge_onnx import EdgeASR, transcribe_long  # noqa: E402


# ---------------------------------------------------------------------------
# Logging and shared model
# ---------------------------------------------------------------------------

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO").upper(),
    format="%(asctime)s %(levelname)s %(name)s: %(message)s",
)
logger = logging.getLogger("openthai-stt")

model: Optional[EdgeASR] = None

# Protect the shared ONNX model if FastAPI and Wyoming receive requests together.
model_lock = asyncio.Lock()


def transcribe_audio(audio: np.ndarray) -> str:
    """Run inference using the single model instance loaded at startup."""
    if model is None:
        raise RuntimeError("OpenThai model is not loaded")
    return transcribe_long(model, audio)


def pcm_to_float32(pcm_bytes: bytes, width: int, channels: int) -> np.ndarray:
    """Decode Wyoming little-endian PCM into mono float32 audio."""
    if not pcm_bytes:
        return np.zeros(0, dtype=np.float32)

    if channels < 1:
        raise ValueError(f"Invalid channel count: {channels}")

    if width == 1:
        # 8-bit PCM is unsigned.
        samples = np.frombuffer(pcm_bytes, dtype=np.uint8).astype(np.float32)
        samples = (samples - 128.0) / 128.0
    elif width == 2:
        samples = (
            np.frombuffer(pcm_bytes, dtype="<i2").astype(np.float32) / 32768.0
        )
    elif width == 3:
        # Convert packed signed 24-bit little-endian PCM to int32.
        raw = np.frombuffer(pcm_bytes, dtype=np.uint8)
        usable = (raw.size // 3) * 3
        raw = raw[:usable].reshape(-1, 3)
        values = (
            raw[:, 0].astype(np.int32)
            | (raw[:, 1].astype(np.int32) << 8)
            | (raw[:, 2].astype(np.int32) << 16)
        )
        values = np.where(values & 0x800000, values - 0x1000000, values)
        samples = values.astype(np.float32) / 8388608.0
    elif width == 4:
        samples = (
            np.frombuffer(pcm_bytes, dtype="<i4").astype(np.float32)
            / 2147483648.0
        )
    else:
        raise ValueError(f"Unsupported PCM sample width: {width} bytes")

    remainder = samples.size % channels
    if remainder:
        samples = samples[:-remainder]

    if channels > 1:
        samples = samples.reshape(-1, channels).mean(axis=1)

    return np.ascontiguousarray(samples, dtype=np.float32)


def prepare_audio(
    pcm_bytes: bytes,
    sample_rate: int,
    sample_width: int,
    channels: int,
) -> np.ndarray:
    """Convert incoming PCM to mono, 16 kHz float32 for OpenThai."""
    if sample_rate <= 0:
        raise ValueError(f"Invalid sample rate: {sample_rate}")

    audio = pcm_to_float32(pcm_bytes, sample_width, channels)

    if audio.size == 0:
        raise ValueError("Received empty audio")

    if sample_rate != TARGET_SAMPLE_RATE:
        audio = librosa.resample(
            audio,
            orig_sr=sample_rate,
            target_sr=TARGET_SAMPLE_RATE,
        )

    audio = np.asarray(audio, dtype=np.float32)
    duration = len(audio) / TARGET_SAMPLE_RATE

    if duration <= 0 or duration > MAX_AUDIO_SECONDS:
        raise ValueError(
            f"Audio duration must be greater than 0 and no more than "
            f"{MAX_AUDIO_SECONDS} seconds (received {duration:.2f}s)"
        )

    return np.ascontiguousarray(audio)


# ---------------------------------------------------------------------------
# Wyoming ASR handler
# ---------------------------------------------------------------------------

ATTRIBUTION = Attribution(
    name="OpenThai 2.1 ASR Edge",
    url="https://github.com/",
)

ASR_INFO = Info(
    asr=[
        AsrProgram(
            name="OpenThai STT",
            attribution=ATTRIBUTION,
            installed=True,
            description="Thai speech recognition powered by OpenThai 2.1 ONNX",
            version="2.1",
            models=[
                AsrModel(
                    name="OpenThai2.1-ASR-Edge",
                    attribution=ATTRIBUTION,
                    installed=True,
                    description="OpenThai 2.1 Edge ONNX model",
                    version="2.1",
                    languages=["th"],
                )
            ],
            supports_transcript_streaming=True,
            requires_external_vad=True,
            prefers_auto_gain_enabled=True,
            prefers_noise_reduction_enabled=True,
        )
    ]
)


class OpenThaiWyomingHandler(AsyncEventHandler):
    """Handle Wyoming ASR with chunked re-transcription."""

    PARTIAL_INTERVAL = 1.5

    def __init__(self, reader, writer):
        super().__init__(reader, writer)

        self.audio_start: Optional[AudioStart] = None
        self.audio_chunks = []
        self.transcribe_request: Optional[Transcribe] = None

        self._partial_task = None
        self._stream_stop = None
        self._last_processed_bytes = 0
        self._last_partial_text = ""

    async def handle_event(self, event: Event) -> bool:

        if Describe.is_type(event.type):
            await self.write_event(ASR_INFO.event())
            return True

        if Transcribe.is_type(event.type):

            self.transcribe_request = Transcribe.from_event(event)

            self.audio_start = None
            self.audio_chunks = []

            self._last_processed_bytes = 0
            self._last_partial_text = ""

            logger.info("Wyoming ASR request received")

            return True

        if AudioStart.is_type(event.type):

            # Stop any previous partial task.
            await self._stop_partial_task()

            self.audio_start = AudioStart.from_event(event)
            self.audio_chunks = []

            self._last_processed_bytes = 0
            self._last_partial_text = ""

            self._stream_stop = asyncio.Event()

            logger.info(
                "Audio started: rate=%s width=%s channels=%s",
                self.audio_start.rate,
                self.audio_start.width,
                self.audio_start.channels,
            )

            # Notify client that transcript streaming has started.
            await self.write_event(
                TranscriptStart(language="th").event()
            )

            # Start background partial transcription.
            self._partial_task = asyncio.create_task(
                self._partial_transcription_loop(),
                name="openthai-partial-transcription",
            )

            return True

        if AudioChunk.is_type(event.type):

            chunk = AudioChunk.from_event(event)

            if self.audio_start is None:

                self.audio_start = AudioStart(
                    rate=chunk.rate,
                    width=chunk.width,
                    channels=chunk.channels,
                )

                self._stream_stop = asyncio.Event()

                await self.write_event(
                    TranscriptStart(language="th").event()
                )

                self._partial_task = asyncio.create_task(
                    self._partial_transcription_loop(),
                    name="openthai-partial-transcription",
                )

            if (
                chunk.rate != self.audio_start.rate
                or chunk.width != self.audio_start.width
                or chunk.channels != self.audio_start.channels
            ):
                logger.warning(
                    "AudioChunk format differs from AudioStart"
                )

            self.audio_chunks.append(chunk.audio)

            return True

        if AudioStop.is_type(event.type):

            await self._finish_transcription()

            return True

        logger.debug(
            "Ignoring unsupported Wyoming event: %s",
            event.type,
        )

        return True

    async def _partial_transcription_loop(self):
        """Periodically re-transcribe accumulated audio."""

        logger.info("Partial transcription task started")

        try:

            while not self._stream_stop.is_set():

                try:
                    await asyncio.wait_for(
                        self._stream_stop.wait(),
                        timeout=self.PARTIAL_INTERVAL,
                    )

                    break

                except asyncio.TimeoutError:
                    pass

                if not self.audio_start or not self.audio_chunks:
                    continue

                # Snapshot accumulated audio.
                pcm_bytes = b"".join(self.audio_chunks)

                # Avoid processing identical audio repeatedly.
                if len(pcm_bytes) <= self._last_processed_bytes:
                    continue

                self._last_processed_bytes = len(pcm_bytes)

                started = time.perf_counter()

                try:

                    audio = await asyncio.to_thread(
                        prepare_audio,
                        pcm_bytes,
                        self.audio_start.rate,
                        self.audio_start.width,
                        self.audio_start.channels,
                    )

                    async with model_lock:
                        text = await asyncio.to_thread(
                            transcribe_audio,
                            audio,
                        )

                    elapsed = time.perf_counter() - started

                    if not text:
                        continue

                    # TranscriptChunk replaces previous text.
                    if text != self._last_partial_text:

                        await self.write_event(
                            TranscriptChunk(text=text).event()
                        )

                        self._last_partial_text = text

                        logger.info(
                            "Partial transcript: %r (%.2fs)",
                            text,
                            elapsed,
                        )

                except Exception:
                    logger.exception(
                        "Partial transcription failed"
                    )

        except asyncio.CancelledError:
            logger.info("Partial transcription task cancelled")
            raise

        finally:
            logger.info("Partial transcription task stopped")

    async def _stop_partial_task(self):
        """Stop background transcription without cancelling active inference."""

        if self._stream_stop is not None:
            self._stream_stop.set()

        if self._partial_task is not None:

            await self._partial_task

            self._partial_task = None

    async def _finish_transcription(self):

        if self._stream_stop is not None:
            await self._stop_partial_task()

        if self.audio_start is None or not self.audio_chunks:

            logger.warning("AudioStop received without audio")

            await self.write_event(
                Transcript(text="", language="th").event()
            )

            if self._stream_stop is not None:
                await self.write_event(TranscriptStop().event())

            self._reset_audio_state()

            return

        started = time.perf_counter()

        try:

            # Combine ALL audio chunks for final transcription.
            pcm_bytes = b"".join(self.audio_chunks)

            audio = await asyncio.to_thread(
                prepare_audio,
                pcm_bytes,
                self.audio_start.rate,
                self.audio_start.width,
                self.audio_start.channels,
            )

            duration = len(audio) / TARGET_SAMPLE_RATE

            async with model_lock:

                text = await asyncio.to_thread(
                    transcribe_audio,
                    audio,
                )

            elapsed = time.perf_counter() - started

            logger.info(
                "Final transcription complete: "
                "%.2fs audio, %.3fs processing, text=%r",
                duration,
                elapsed,
                text,
            )

            # Send final transcript.
            await self.write_event(
                Transcript(
                    text=text,
                    language="th",
                ).event()
            )

        except Exception:

            logger.exception(
                "Wyoming final transcription failed"
            )

            await self.write_event(
                Transcript(text="", language="th").event()
            )

        finally:

            # Close streaming response.
            if self._stream_stop is not None:
                await self.write_event(
                    TranscriptStop().event()
                )

            self._reset_audio_state()

    def _reset_audio_state(self):

        self.audio_start = None
        self.audio_chunks = []
        self.transcribe_request = None

        self._stream_stop = None
        self._partial_task = None

        self._last_processed_bytes = 0
        self._last_partial_text = ""

    async def disconnect(self):

        await self._stop_partial_task()

        self._reset_audio_state()


# ---------------------------------------------------------------------------
# FastAPI + Wyoming lifecycle
# ---------------------------------------------------------------------------

async def run_wyoming_server():
    server = AsyncServer.from_uri(WYOMING_URI)
    logger.info("Starting Wyoming server on %s", WYOMING_URI)
    await server.run(
        lambda reader, writer: OpenThaiWyomingHandler(reader, writer)
    )


@asynccontextmanager
async def lifespan(app: FastAPI):
    global model

    logger.info("Loading OpenThai ASR model...")
    started = time.perf_counter()

    model = EdgeASR(MODEL_DIR, head=HEAD, threads=THREADS)

    logger.info(
        "OpenThai model loaded in %.2fs (head=%s, threads=%s)",
        time.perf_counter() - started,
        HEAD,
        THREADS,
    )

    wyoming_task = asyncio.create_task(
        run_wyoming_server(),
        name="openthai-wyoming-server",
    )

    # Give the listener a moment to start and surface immediate bind errors.
    await asyncio.sleep(0.2)
    if wyoming_task.done():
        exception = wyoming_task.exception()
        if exception is not None:
            raise exception
        raise RuntimeError("Wyoming server stopped unexpectedly")

    app.state.wyoming_task = wyoming_task

    try:
        yield
    finally:
        logger.info("Shutting down OpenThai STT")
        wyoming_task.cancel()
        try:
            await wyoming_task
        except asyncio.CancelledError:
            pass
        model = None


app = FastAPI(
    title="OpenThai STT API",
    version="1.1.0",
    lifespan=lifespan,
)


@app.get("/health")
def health():
    return {
        "status": "ok" if model is not None else "loading",
        "model": "OpenThai2.1-ASR-Edge",
        "head": HEAD,
        "wyoming": WYOMING_URI,
    }


@app.post("/transcribe")
async def transcribe(file: UploadFile = File(...)):
    if model is None:
        raise HTTPException(status_code=503, detail="Model not loaded")

    started = time.perf_counter()

    try:
        content = await file.read()

        if len(content) > 100 * 1024 * 1024:
            raise HTTPException(status_code=413, detail="Audio file too large")

        audio, sample_rate = sf.read(
            io.BytesIO(content),
            dtype="float32",
            always_2d=False,
        )

        if audio.ndim > 1:
            audio = audio.mean(axis=1)

        if sample_rate != TARGET_SAMPLE_RATE:
            audio = librosa.resample(
                audio,
                orig_sr=sample_rate,
                target_sr=TARGET_SAMPLE_RATE,
            )

        audio = np.asarray(audio, dtype=np.float32)
        duration = len(audio) / TARGET_SAMPLE_RATE

        if duration <= 0 or duration > MAX_AUDIO_SECONDS:
            raise HTTPException(
                status_code=400,
                detail=(
                    f"Audio duration must be greater than 0 and no more "
                    f"than {MAX_AUDIO_SECONDS} seconds"
                ),
            )

        async with model_lock:
            text = await asyncio.to_thread(transcribe_audio, audio)

        elapsed = time.perf_counter() - started

        return {
            "text": text,
            "duration": round(duration, 2),
            "processing_time": round(elapsed, 3),
            "real_time_factor": round(duration / elapsed, 2),
        }

    except HTTPException:
        raise
    except Exception as error:
        logger.exception("Transcription failed")
        raise HTTPException(status_code=500, detail=str(error))


@app.get("/")
def root():
    return {
        "service": "OpenThai STT",
        "status": "running",
        "api_docs": "/docs",
        "wyoming": WYOMING_URI,
    }
