<div align="center">

# PST Community Scripts

### Smart Home & Infrastructure Deployment Toolkit

**Simplifying Smart Home Infrastructure, One Script at a Time.**

An open-source collection of deployment tools and automation scripts developed by **Perfect Smart Thing** to make smart home and infrastructure deployment easier, faster, and more accessible.

[GitHub Repository](https://github.com/PerfectSmartThing/pst-community-scripts)

[🇬🇧 English](#english) · [🇹🇭 ภาษาไทย](#thai)

</div>

---

<a id="english"></a>

## 🇬🇧 English

### About the Project

**PST Community Scripts** is an open-source project maintained by **Perfect Smart Thing**.

Our goal is to simplify the deployment and management of smart home infrastructure through automated installation scripts, standardized configurations, and practical system utilities.

We believe that deploying smart home infrastructure should not require users to manually execute dozens of complicated terminal commands.

Whether you are a Home Assistant enthusiast, a Proxmox administrator, or a smart home professional, PST Community Scripts aims to make infrastructure deployment more straightforward and accessible.

### ✨ Features

- **Automated Installation** — Deploy supported applications through interactive installation scripts.
- **Proxmox Integration** — Designed to simplify deployment in Proxmox environments.
- **Home Assistant Integration** — Tools designed to work with the Home Assistant ecosystem.
- **Standardized Deployment** — Consistent installation workflows and configurations.
- **Community Driven** — Built to be extended, improved, and shared with the community.

### 📦 Available Scripts

| Application | Description | Status |
| --- | --- | --- |
| OpenThai STT + Wyoming | Thai Speech-to-Text integration for Home Assistant | ✅ Tested |

#### OpenThai STT + Wyoming

Deploy a Thai Speech-to-Text server powered by **OpenThai 2.1 ASR Edge** with **Wyoming Protocol** support.

The installer automates the deployment process, including:

- Debian 12 LXC environment provisioning.
- Required system dependencies.
- Python virtual environment.
- OpenThai 2.1 ASR Edge installation.
- Wyoming Protocol server configuration.
- Systemd service setup.
- Service and connectivity verification.

Once deployed, the Wyoming server can be connected to Home Assistant through its **Wyoming integration**.

**Official Model Documentation:** iApp — OpenThai Speech-to-Text Edge

### 🚀 Quick Start

Run the following command from your **Proxmox VE Shell**:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/PerfectSmartThing/pst-community-scripts/main/install.sh)"
```

The interactive menu will guide you through the available tools.

Select the desired application and follow the on-screen instructions.

### 🖥️ System Requirements

**Platform**

- Proxmox VE
- Root access to Proxmox VE

**Requirements**

- Internet connectivity.
- Sufficient resources for the selected application.
- Available storage for deployment.
- A compatible Home Assistant installation for Home Assistant integrations.

> [!NOTE]
> Specific requirements may vary depending on the selected script.

### 📁 Repository Structure

```text
pst-community-scripts/
├── install.sh
├── lib/
│   └── common.sh
├── scripts/
│   └── install-openthai.sh
├── payload/
│   └── server.py
├── docs/
├── LICENSE
└── README.md
```

### 🔒 Safety & Security

PST Community Scripts is designed to automate system deployment. Some scripts may install software, modify system configurations, create containers, or register system services.

> [!WARNING]
> Please consider the following before execution:
>
> - Review scripts before running them in production environments.
> - Run scripts with appropriate privileges.
> - Ensure sufficient system resources are available.
> - Never store passwords, API keys, or sensitive credentials in the repository.
> - Always maintain appropriate backups of important systems.
>
> Use these scripts at your own discretion.

### 🤝 Contributing

Contributions from the community are welcome!

If you encounter an issue, have an improvement suggestion, or would like to contribute a new installation script, feel free to:

- Open an [Issue](https://github.com/PerfectSmartThing/pst-community-scripts/issues).
- Submit a [Pull Request](https://github.com/PerfectSmartThing/pst-community-scripts/pulls).
- Share feedback and deployment experiences.

When reporting an issue, please include:

- Proxmox VE version.
- Operating system and version.
- Relevant installation logs.
- Steps to reproduce the issue.

Please remove any sensitive information from logs before sharing.

### 📄 License

This project is distributed under the license specified in the repository's [LICENSE](LICENSE) file.

### Maintained By

**Perfect Smart Thing Co., Ltd.**

Smart Home | Home Automation | Infrastructure

- Website: <https://perfectsmartthing.com>
- GitHub: <https://github.com/PerfectSmartThing>

---

<a id="thai"></a>

## 🇹🇭 ภาษาไทย

### เกี่ยวกับโครงการ

**PST Community Scripts** เป็นโครงการ Open-source ที่พัฒนาและดูแลโดยบริษัท **Perfect Smart Thing**

จุดประสงค์ของเราคือการทำให้การติดตั้งและจัดการระบบ Smart Home Infrastructure เป็นเรื่องง่ายขึ้น ผ่านสคริปต์ติดตั้งอัตโนมัติ การกำหนดค่าระบบที่เป็นมาตรฐาน และเครื่องมือที่ช่วยลดขั้นตอนการทำงานที่ซับซ้อน

เราเชื่อว่าการติดตั้งระบบ Smart Home ไม่ควรจำเป็นต้องอาศัยความรู้เชิงลึกหรือการพิมพ์คำสั่ง Terminal จำนวนมากด้วยตนเอง

ไม่ว่าคุณจะเป็นผู้ใช้งาน Home Assistant ผู้ดูแลระบบ Proxmox หรือผู้ให้บริการติดตั้ง Smart Home เราต้องการให้ PST Community Scripts เป็นเครื่องมือที่ช่วยให้ทุกคนเข้าถึงการติดตั้งระบบ Infrastructure ได้ง่ายขึ้น

### ✨ ความสามารถ

- **Automated Installation** — ติดตั้งแอปพลิเคชันผ่านเมนูและสคริปต์อัตโนมัติ
- **Proxmox Integration** — ออกแบบมาเพื่อช่วยลดความซับซ้อนในการติดตั้งระบบบน Proxmox
- **Home Assistant Integration** — รองรับเครื่องมือที่ทำงานร่วมกับระบบนิเวศ Home Assistant
- **Standardized Deployment** — ใช้รูปแบบการติดตั้งและการกำหนดค่าที่เป็นมาตรฐานเดียวกัน
- **Community Driven** — เปิดโอกาสให้ Community เข้ามามีส่วนร่วม พัฒนา และแบ่งปันเครื่องมือร่วมกัน

### 📦 สคริปต์ที่พร้อมใช้งาน

| แอปพลิเคชัน | รายละเอียด | สถานะ |
| --- | --- | --- |
| OpenThai STT + Wyoming | ระบบแปลงเสียงภาษาไทยเป็นข้อความสำหรับ Home Assistant | ✅ ผ่านการทดสอบแล้ว |

#### OpenThai STT + Wyoming

ระบบติดตั้ง Thai Speech-to-Text Server โดยใช้ **OpenThai 2.1 ASR Edge** พร้อมรองรับ **Wyoming Protocol** เพื่อเชื่อมต่อกับ Home Assistant

ระบบ Installer ช่วยจัดการขั้นตอนต่าง ๆ โดยอัตโนมัติ ได้แก่

- สร้าง Debian 12 LXC Environment
- ติดตั้ง Dependencies ที่จำเป็น
- สร้าง Python Virtual Environment
- ติดตั้ง OpenThai 2.1 ASR Edge
- ตั้งค่า Wyoming Protocol Server
- ตั้งค่า Systemd Service
- ตรวจสอบการทำงานและการเชื่อมต่อ

เมื่อติดตั้งเสร็จแล้ว สามารถนำ Wyoming Server ไปเชื่อมต่อกับ Home Assistant ผ่าน **Wyoming Integration** ได้ทันที

**เอกสารทางการของโมเดล:** iApp — OpenThai Speech-to-Text Edge

### 🚀 วิธีติดตั้ง

เปิด **Proxmox VE Shell** และรันคำสั่งต่อไปนี้

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/PerfectSmartThing/pst-community-scripts/main/install.sh)"
```

ระบบจะแสดงเมนูหลักเพื่อให้เลือกเครื่องมือที่ต้องการติดตั้ง

เลือกแอปพลิเคชันที่ต้องการ จากนั้นทำตามขั้นตอนที่แสดงบนหน้าจอ

### 🖥️ ความต้องการของระบบ

**แพลตฟอร์ม**

- Proxmox VE
- สิทธิ์ Root บน Proxmox VE

**ข้อกำหนด**

- สามารถเชื่อมต่ออินเทอร์เน็ตได้
- มีทรัพยากรระบบเพียงพอสำหรับแอปพลิเคชันที่ต้องการติดตั้ง
- มีพื้นที่จัดเก็บข้อมูลเพียงพอ
- มี Home Assistant ที่รองรับ สำหรับเครื่องมือที่ต้องเชื่อมต่อกับ Home Assistant

> [!NOTE]
> ข้อกำหนดเฉพาะอาจแตกต่างกันตามแต่ละ Installer

### 📁 โครงสร้าง Repository

```text
pst-community-scripts/
├── install.sh
├── lib/
│   └── common.sh
├── scripts/
│   └── install-openthai.sh
├── payload/
│   └── server.py
├── docs/
├── LICENSE
└── README.md
```

### 🔒 ความปลอดภัย

PST Community Scripts เป็นเครื่องมือที่ช่วยทำงานติดตั้งและกำหนดค่าระบบโดยอัตโนมัติ สคริปต์บางรายการอาจมีการติดตั้งซอฟต์แวร์ แก้ไขการตั้งค่าระบบ สร้าง Container หรือสร้าง System Service

> [!WARNING]
> โปรดคำนึงถึงข้อควรปฏิบัติดังต่อไปนี้
>
> - ตรวจสอบ Source Code ก่อนนำไปใช้งานในระบบ Production
> - ใช้สิทธิ์การทำงานให้เหมาะสมกับแต่ละสคริปต์
> - ตรวจสอบทรัพยากรระบบก่อนเริ่มติดตั้ง
> - ห้ามจัดเก็บ Password, API Keys หรือข้อมูลสำคัญไว้ใน Repository
> - ควรสำรองข้อมูลระบบที่สำคัญก่อนดำเนินการ
>
> การใช้งานสคริปต์อยู่ภายใต้ความรับผิดชอบของผู้ใช้งาน

### 🤝 การมีส่วนร่วมในโครงการ

เรายินดีต้อนรับทุกคนที่ต้องการมีส่วนร่วมในการพัฒนา PST Community Scripts

หากพบปัญหา ต้องการเสนอแนะการปรับปรุง หรือมีความประสงค์จะพัฒนา Installer ใหม่ สามารถมีส่วนร่วมได้ผ่านช่องทางต่อไปนี้

- เปิด [Issue](https://github.com/PerfectSmartThing/pst-community-scripts/issues) เพื่อรายงานปัญหา
- ส่ง [Pull Request](https://github.com/PerfectSmartThing/pst-community-scripts/pulls) เพื่อเสนอการแก้ไขหรือเพิ่มความสามารถ
- แบ่งปันความคิดเห็นและประสบการณ์การใช้งาน

หากต้องการรายงานปัญหา กรุณาระบุข้อมูลต่อไปนี้

- Proxmox VE Version
- Operating System และ Version
- Installation Logs ที่เกี่ยวข้อง
- ขั้นตอนที่ทำให้เกิดปัญหา

โปรดลบข้อมูลสำคัญหรือข้อมูลส่วนตัวออกจาก Log ก่อนเผยแพร่

### 📄 License

โครงการนี้เผยแพร่ภายใต้ License ที่ระบุไว้ในไฟล์ [LICENSE](LICENSE) ของ Repository

### ดูแลและพัฒนาโดย

**บริษัท Perfect Smart Thing จำกัด**

Smart Home | Home Automation | Infrastructure

- เว็บไซต์: <https://perfectsmartthing.com>
- GitHub: <https://github.com/PerfectSmartThing>

---

<div align="center">

**Built with ❤️ by Perfect Smart Thing**

*Making Smart Home Infrastructure Easier for Everyone.*

</div>
