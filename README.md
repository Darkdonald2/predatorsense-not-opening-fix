# PredatorSense not opening: fix

Fixes Acer PredatorSense when it **shows the loading animation, then closes** and the main window never appears. There is no error message, and the Turbo button and keyboard lighting usually still work.

It can also fix **GPU Overclocking being greyed out** with "Overclocking is only available when the AC adapter is plugged in" while the laptop is plugged in.

## Does this match your problem?

Open this file in Notepad:

```
C:\ProgramData\OEM\PredatorSense\Feature.ini
```

If it has no `[AdapterType]` section, this fix is likely to help. If the section is there with `SupportTwoAC=0` or `SupportTwoAC=1`, your problem has a different cause.

## Fix it by hand

1. Close PredatorSense.
2. Open Notepad as administrator, then open the file above.
3. Make a copy of the file somewhere safe.
4. Add these two lines at the very end and save:

   ```ini
   [AdapterType]
   SupportTwoAC=0
   ```

5. Open PredatorSense.

## Or use the script

Download `Fix-PredatorSense.ps1`, open PowerShell in the folder you saved it to, and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\Fix-PredatorSense.ps1
```

It asks for administrator approval, makes a backup next to the original file, and adds the two lines. If the setting is already there, it changes nothing.

To undo it:

```powershell
powershell -ExecutionPolicy Bypass -File .\Fix-PredatorSense.ps1 -Undo
```

## Why it happens

PredatorSense has two parts: the app from the Microsoft Store, and a service from Acer's installer. The Store app can be newer than the service.

1. The newer app reads `SupportTwoAC` from `Feature.ini`, a file that belongs to the service.
2. An older service's file does not have that setting, so the app gets a blank value and its charger check fails.
3. While loading, the app waits for its checks to pass. When they don't, it closes itself without an error.

On the affected laptop, the failed check raced against another part of the startup code, so the app opened once in a while. That may be why reinstalling seems to help and then stops working.

## Tested on

| | |
|---|---|
| Laptop | Acer Predator Triton 500 (PT515-51) |
| Windows | Windows 11 |
| PredatorSense app (Store) | 3.0.3196.0 |
| PredatorSense service | 3.00.3136 |

Before the fix, nearly every launch failed. After it, 6 out of 6 worked, and the GPU Overclocking menu came back.

It has only been tested on this one laptop. If you try it on another model, please open an issue and say whether it worked, with your model and both version numbers.

## Good to know

- Reinstalling or updating the PredatorSense service may replace `Feature.ini`. If the problem comes back, apply the fix again.
- `0` means a normal, single charger. A few Predator models use two chargers. They have not been tested.

This is an unofficial fix and is not affiliated with or supported by Acer. Use it at your own risk.
