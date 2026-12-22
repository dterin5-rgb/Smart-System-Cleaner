![GitHub all releases]![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/%20dwin5-rgb/Smart-System-Cleaner/total)



 # Smart System Cleaner (SAFE v10.1)

A lightweight, transparent, and portable GUI utility for safely cleaning Windows 10 and Windows 11. No installation required, no background services, and no hidden system modifications.

*(Русское описание ниже / Russian description below)*

## Key Features (English)
* **System Temp & Folder Cache** — Scan and safely move temporary files and cache folders (Temp, Cache, __pycache__, CrashDumps) to the Recycle Bin.
* **Browser & GPU Shader Cache** — Clean cache for Chrome, Edge, Opera, Firefox, Brave, and Yandex Browser, plus NVIDIA, AMD, and DirectX shader caches (passwords and bookmarks remain untouched).
* **Duplicate & Large Files Finder** — Find exact file duplicates using SHA-256 hashing and list the Top 50 largest files.
* **Installed Programs & AppData Maintenance** — Detect orphaned program entries (with automatic .reg backup before removal) and leftover folders in AppData.
* **Recycle Bin & RAM Process Manager** — Quick Recycle Bin cleanup and easy termination of memory-heavy background processes.

## Safety & Transparency
* **Preview Before Action:** Nothing is deleted automatically. Every scan opens an interactive checklist with file sizes so you stay in full control.
* **System Protection:** Critical Windows directories (Windows, Program Files, ProgramData, pagefiles, and Windows Defender folders) are strictly blocked from scanning and deletion.
* **Open Source:** Full PowerShell source code (SmartCleaner_EN.ps1 & SmartCleaner.ps1) is included in this repository for complete auditability.
* **Note on VirusTotal:** Compiled ps2exe binaries may trigger 3–5 generic/ML false positives on minor heuristic scanners while major engines (Microsoft Defender, Kaspersky, Dr.Web, ESET, Bitdefender) report clean. You can always inspect or run the .ps1 source directly.

---

## Основные возможности (Русский)
* **Системный Temp и кэш папок** — поиск и безопасное перемещение временных файлов и папок кэша в Корзину с предварительным просмотром.
* **Очистка кэша браузеров и видеокарты** — поддержка Chrome, Яндекс.Браузера, Edge, Opera, Firefox, а также кэша шейдеров NVIDIA, AMD и DirectX.
* **Поиск дубликатов и крупных файлов** — поиск точных копий по хэшу SHA-256 и вывод Топ-50 самых тяжелых файлов.
* **Обслуживание списка программ и AppData** — поиск следов удалённых программ (с автобэкапом реестра .reg) и остаточных папок в AppData.
* **Очистка Корзины и диспетчер ОЗУ** — быстрая очистка Корзины Windows и удобное завершение ресурсоемких процессов.
