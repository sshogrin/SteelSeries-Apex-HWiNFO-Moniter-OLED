# HWiNFO64 OLED Monitor (SteelSeries Apex)

![HWiNFO64 OLED Monitor Preview](images/oled_preview.gif)

Displays a rotating 4-page hardware telemetry dashboard (**CPU**, **GPU**, **RAM**, and **TEMP**) with custom pixel-art icons directly on your **SteelSeries Apex** keyboard OLED screen (`128x40`) via **SteelSeries GG GameSense**.

## What It Displays (Rotates Every 4 Seconds)

| CPU Page | GPU Page |
| :---: | :---: |
| ![CPU OLED](images/oled_cpu.png) | ![GPU OLED](images/oled_gpu.png) |

| RAM Page | TEMP Page |
| :---: | :---: |
| ![RAM OLED](images/oled_ram.png) | ![TEMP OLED](images/oled_temp.png) |

1. **CPU:** Total CPU load (`%`) and live boost frequency (`GHz`)
2. **GPU:** NVIDIA GPU utilization (`%`) and live core clock (`MHz`) via `nvidia-smi`
3. **RAM:** Memory usage (`%`) and used / total capacity (`GB`)
4. **TEMP:** Live **CPU** temperature (via HWiNFO64 Gadget reporting) and **GPU** temperature (`°C`)

---

## Requirements

1. **Windows 10 or Windows 11** (uses built-in Windows PowerShell—no Python, VBScript wrappers, or third-party runtimes required).
2. **SteelSeries GG** installed and running with a `128x40` OLED keyboard (such as Apex Pro, Apex 7, or Apex 5).
3. **HWiNFO64** (Freeware or Pro) with **Gadget reporting enabled** for CPU temperature:
   - Open **HWiNFO64 Sensors**.
   - Right-click your primary **CPU Package / Tctl/Tdie** temperature sensor → **Settings** (or open HWiNFO **Settings** → **HWiNFO Gadget** tab).
   - Enable **Report value in Gadget** for that CPU temperature sensor (this writes to `HKCU\Software\HWiNFO64\VSB` with **no 12-hour freeware timeout**).
   - *(Recommended)* Enable **Auto Start** and **Minimize Sensors on Startup** in HWiNFO64 settings.
4. **NVIDIA GPU Driver** (`nvidia-smi`) for GPU load, clock speed, and temperature readouts.

---

## Installation (1-Click Automatic)

1. Download the latest release ZIP from GitHub and **extract the entire folder** (do not run the installer directly inside the ZIP preview).
2. Right-click **`Install_ApexMonitor.bat`** and select **Run as administrator**.
   - *(Running as administrator allows Windows to create `C:\Scripts\ApexMonitor`. If run without administrator privileges, the installer automatically falls back to `%LOCALAPPDATA%\ApexMonitor`.)*
3. The installer will automatically:
   - Create `C:\Scripts\ApexMonitor` and copy `apex_hwinfo.ps1`, `Install_ApexMonitor.bat`, and `Uninstall_ApexMonitor.bat` there.
   - Unblock the downloaded files so Windows PowerShell runs the script cleanly.
   - Register a silent background task (**`Apex HWiNFO Monitor`**) in Windows Task Scheduler under your user session that starts **25 seconds after Windows logon** (giving SteelSeries GG and HWiNFO64 time to initialize).
   - Launch the monitor immediately in the background with no visible console window.

*(Note: Once installed, you can safely delete the extracted download folder—both the script and the uninstaller remain inside `C:\Scripts\ApexMonitor`.)*

---

## Enabling in SteelSeries GG

1. Open **SteelSeries GG** → **Engine** → **Apps**.
2. Locate **HWiNFO64 OLED Monitor** (by `sshogrin`) and ensure it is toggled **ON**.

---

## Uninstallation

1. Open `C:\Scripts\ApexMonitor` (or your extracted release folder), right-click **`Uninstall_ApexMonitor.bat`**, and select **Run as administrator**.
2. The uninstaller will:
   - Stop the silent background PowerShell process.
   - Remove the **`Apex HWiNFO Monitor`** task from Windows Task Scheduler.
   - Unregister the **HWiNFO64 OLED Monitor** card from SteelSeries GG.
   - Delete the `ApexMonitor` install folder.

---

## Troubleshooting

- **CPU temperature shows `--°C`:**
  - Open **HWiNFO64 Sensors**, right-click your CPU temperature sensor, and verify **Report value in Gadget** is checked (and that the sensor label contains `CPU`).
- **GPU stats show `--`:**
  - GPU metrics use `nvidia-smi`, which is included automatically with standard NVIDIA GeForce/Studio drivers.
- **OLED screen stays blank after a reboot:**
  - Wait ~30 seconds after logging into Windows for the 25-second startup delay to complete, and confirm both **SteelSeries GG** and **HWiNFO64** start automatically with Windows.
