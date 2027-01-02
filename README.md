# PowerGadget

A library and the `PowerLog` command for macOS on Intel. They take the place of Intel Power Gadget.

iStat Menus and other programs read the processor's power and clocks through Intel Power Gadget. Its driver lets any program read and write processor registers and map physical memory. Intel [recommends removing it](https://www.intel.com/content/www/us/en/security-center/advisory/intel-sa-01037.html) and makes no new version.

This project replaces the framework and the `PowerLog` command. The functions have the names from Intel's [description of the API](https://web.archive.org/web/20191230201750/https://software.intel.com/en-us/blogs/2012/12/13/using-the-intel-power-gadget-api-on-mac-os-x), so programs written for Intel's framework find this one. No code in it comes from Intel.

## UX481: standalone PowerLog (experimental)

The UX481FA and UX481FL do not need the UX582 register driver for this build. Compile both files together on Intel macOS. Use a new output file. Do not run `install.sh` or load the UX582 kext on a UX481.

```sh
clang -arch x86_64 -O2 -DPOWERLOG_COUNTERS_ONLY PowerLog.c PowerGadget.c \
  -framework CoreFoundation -framework IOKit -o PowerLog-UX481
./PowerLog-UX481 -duration 30 -resolution 100 -file ux481.csv -verbose
```

This build uses the Intel [XNU power counters](https://github.com/apple-oss-distributions/xnu/blob/xnu-12377.121.6/osfmk/i386/Diagnostics.c#L187-L297). It expects four physical cores and four or eight hardware threads. It logs sampled awake time, CPU utilization, mean active CPU clock, package watts and cumulative package joules. A blank clock means no active cycles were available. Intervals spanning sleep or a CPU counter reset are skipped. The command fails if the package counter never advances.

This five-column CSV is not the Intel file format. It omits temperatures, limits, requested clocks and GPU measurements. The kernel interface is not a stable API. Compare with `powermetrics` over the same interval before relying on the readings. Haven't tested on a UX481.

## Install the full framework on UX582LR

Uninstall Intel Power Gadget first. [ProcessorReadings](https://github.com/magnaprog/ProcessorReadings) must be loaded.

Download the installer from [Releases](https://github.com/magnaprog/PowerGadget/releases) and open it. It is not signed with an Apple developer account, so macOS blocks it the first time. To allow it, choose **Open Anyway** in System Settings, Privacy & Security.

You can also build it with Apple's command line tools. Check the library on the laptop, then install it:

```sh
clang -o /tmp/check check.c PowerGadget.c -framework IOKit -framework CoreFoundation && /tmp/check
sudo ./install.sh
```

The check takes 5 seconds, loads all threads for 2 of them, and ends with `passed`. `bash package.sh` makes the installer.

To remove it, delete `/Library/Frameworks/IntelPowerGadget.framework`, `/Applications/Intel Power Gadget`, and `/Library/Extensions/EnergyDriver.kext`.

## PowerLog

```sh
cd "/Applications/Intel Power Gadget"
./PowerLog -duration 60 -resolution 100 -file ~/minute.csv
./PowerLog -file ~/build.csv -cmd make -C ~/project
```

The file has the 24 columns of Intel's version 3.7.0 and four more for the graphics unit. The resolution is in milliseconds, 50 by default. `-cmd` must come last, and PowerLog ends with the exit status of the command.

## Where the values come from

| Value | Source |
|---|---|
| Energy of the package, cores, graphics unit, and memory | Power statistics of the macOS kernel |
| Clock and use of each core | The same |
| Temperatures, requested clocks, power limits, graphics clock | ProcessorReadings, a fixed list of registers it only reads |
| Use of the graphics unit | macOS's Intel graphics driver |
| Base clock and highest clock | The processor's own description |

`powermetrics` and this library measured the same six seconds on Ventura:

| | Two busy threads | Six busy threads |
|---|---|---|
| `powermetrics` | 32.57 W, 4290 MHz | 54.87 W, 3695 MHz |
| This library | 32.56 W, 4284 MHz | 55.43 W, 3701 MHz |

## Limits

- `ReadMSR` always returns false, and the `EnergyDriver` functions are missing. They reach any register or memory address.
- There is no window with graphs.
- Two samples with a sleep between them give no answer, and PowerLog leaves that row out.
- The energy counter starts again after 262144 J, 44 minutes at 100 W. Take samples more often than that.
- Tested with iStat Menus 6 on the UX582LR only, on macOS 13.7.8 and 26.7.5.

## License and disclaimer

Copyright (c) 2026 Kevin Lee.

[GNU GPL v3](LICENSE), without any warranty. You use it at your own risk. This is an independent project, which Intel and Apple did not make or approve.
