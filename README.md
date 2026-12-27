# Windows Display Toggle

Quickly switch your Windows display between **Landscape** and **Portrait** orientations using a custom keyboard shortcut.

The script automatically toggles between:

- **Portrait Mode:** 90° rotation with 150% display scaling.
- **Landscape Mode:** Default orientation (0°) with 100% display scaling.

No need to open Windows Settings every time!

## Requirements

- Windows 10/11.
- [MultiMonitorTool](https://www.nirsoft.net/utils/multi_monitor_tool.html) by NirSoft.
- PowerShell (included with Windows).

## Installation

### 1. Download MultiMonitorTool

Download MultiMonitorTool from its [official website](https://www.nirsoft.net/utils/multi_monitor_tool.html).

Extract the downloaded files into an easily accessible folder.

For example:

```text
C:\Tool\
```

Make sure `MultiMonitorTool.exe` is inside this folder.

### 2. Add the PowerShell Script

Download `ToggleDisplay.ps1` from this repository.

Place it in the same folder as `MultiMonitorTool.exe`.

Your folder structure should look like this:

```text
C:\Tool\
│
├── MultiMonitorTool.exe
└── ToggleDisplay.ps1
```

### 3. Create a Desktop Shortcut

1. Right-click on your desktop.
2. Select **New → Shortcut**.
3. In the location field, enter the following command:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Tool\ToggleDisplay.ps1"
```

4. Click **Next**.
5. Give the shortcut a name, such as `i like cats`.
6. Click **Finish**.

**Note:** If you placed the files somewhere other than `C:\Tool`, replace the script path in the command with your actual path.

### 4. Assign a Keyboard Shortcut

1. Right-click the newly created desktop shortcut.
2. Select **Properties**.
3. Open the **Shortcut** tab.
4. Click the **Shortcut key** field.
5. Press your preferred keyboard combination.
6. Click **Apply**, then **OK**.

Choose a combination that does not conflict with existing Windows or application shortcuts.

*(Personally, I use `Ctrl + Shift + Alt + S`.)*

## Customization

You can customize the target display and scaling percentages without changing the script's logic.

### 1. Choosing Your Display

By default, the script targets:

```powershell
$monitor = "\\.\DISPLAY1"
```

To identify your available displays, open PowerShell and run:

```powershell
$tool = "C:\Tool\MultiMonitorTool.exe"
$csv = "$env:TEMP\monitors.csv"

& $tool /scomma $csv

Import-Csv $csv |
    Select-Object Name, Resolution, Orientation, 'Current Scale' |
    Format-Table -AutoSize

Remove-Item $csv -Force
```

This will display information about your connected monitors, including their names, resolutions, orientations, and scaling percentages.

Example output:

```text
Name          Resolution    Orientation    Current Scale
----          ----------    -----------    -------------
\\.\DISPLAY1  1920 x 1080   Default        100%
\\.\DISPLAY2  1080 x 1920   90 Degrees     150%
```

Find the display you want to control, then replace `DISPLAY1` in the script with its corresponding identifier.

For example:

```powershell
$monitor = "\\.\DISPLAY2"
```

### 2. Custom Display Scaling

You can choose your preferred scaling percentage for each mode.

Find the following section in `ToggleDisplay.ps1`:

```powershell
if ($old.Portrait) {
    $targetOrientation = 0
    $targetScale = 100  # Change this value to your preferred Landscape scaling percentage.
}
else {
    $targetOrientation = 90
    $targetScale = 150  # Change this value to your preferred Portrait scaling percentage.
}
```

Simply replace `100` and `150` with your preferred scaling percentages.

**You can change these values to any scaling percentage supported by your Windows display configuration.**

No other changes are required.

## How It Works

The script:

- Detects the current display orientation and scaling.
- Determines which mode to switch to.
- Applies the new orientation and scaling.
- Verifies that the changes were successfully applied.
- Attempts to restore the original display settings if something goes wrong.

## Disclaimer

This is an independent project and is not affiliated with NirSoft.

MultiMonitorTool is developed and distributed by NirSoft. Please download it from its official website.

Use at your own discretion.