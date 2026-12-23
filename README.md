# pluto-personalities

Personality packages for the ADALM-PLUTO (Zynq XC7Z010).

A personality is one function of the Pluto. It contains an FPGA bitstream, a
Zephyr application for CPU1, and the init scripts that start and stop them.
This repository makes one `.ipk` package for each personality. Linux on CPU0
installs the package with `opkg` and starts it with the `personality` tool.

This repository does not build the bitstream or the Zephyr application. It
packages the outputs of the other repositories.

## Related repositories

| Repository                                                       | Purpose                                                                          | Use in this process                                              |
| ---------------------------------------------------------------- | -------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| [pluto-hdl](https://github.com/cweave72/pluto-hdl)               | FPGA designs. Vivado build.                                                      | Supplies the bitstream (`FPGA_BIN`).                             |
| [zephyr-workspace](https://github.com/cweave72/zephyr-workspace) | Zephyr build environment, applications, and the board `pluto_cpu1`.              | Supplies the CPU1 program (`ZEPHYR_ELF`).                        |
| [pluto-yocto-wks](https://github.com/cweave72/pluto-yocto-wks)   | Yocto workspace. Builds and boots the Linux image. Contains the platform manual. | Supplies the Linux image with `opkg` and the `personality` tool. |

## Repository layout

```
personality.mk              common make rules
scripts/personality-pack    makes the .ipk
<name>/                     one directory for each personality
  Makefile                  includes personality.mk
  personality.sh.example    parameters, template
  personality.sh            parameters, local copy (not in git)
  init/NN_<word>.sh         init scripts
  build/                    the .ipk files (not in git)
```

| Personality  | Function                                                                                                    |
| ------------ | ----------------------------------------------------------------------------------------------------------- |
| `pluto-demo` | PL design `pluto_demo` with the Zephyr application `pluto_hello_fpga`. Tests the PL interrupt path to CPU1. |
| `pluto-net`  | Zephyr application `pluto_net`: RPC server on port 15201 of the Pluto. No PL design.                        |

## Process

```
pluto-hdl             zephyr-workspace          pluto-yocto-wks
    |                         |                        |
    | .bit.bin                | zephyr.elf             | Linux image
    v                         v                        |
  pluto-personalities: make ipk                        |
    |                                                  |
    | personality-<name>_<version>_all.ipk             |
    v                                                  v
  Pluto: opkg install  ->  personality start <name>  (Linux on CPU0)
```

The steps use `pluto-demo` as the example.

### On the host

1. Build the bitstream. In `pluto-hdl/workspace/projects/pluto_demo`:

   ```
   make all
   ```

   Output: `pluto-hdl/export/pluto_demo/pluto_demo_top.bit.bin`.

2. Build the Zephyr application. In
   `zephyr-workspace/applications/pluto_hello_fpga`:

   ```
   make BOARD=pluto_cpu1 PRISTINE=y build
   ```

   Output: `build/zephyr/zephyr.elf` in the same directory.

3. First time only: make the local parameter file. In
   `pluto-personalities/pluto-demo`:

   ```
   cp personality.sh.example personality.sh
   ```

   Set the paths in `personality.sh`.

4. Set `VERSION` in `personality.sh`. Then make the package:

   ```
   make ipk
   ```

   Output: `build/personality-pluto-demo_<version>_all.ipk` in the same
   directory.

5. Boot the Pluto with the Linux image from `pluto-yocto-wks`. If the image
   is in flash, connect the power. The `pluto-yocto-wks` README gives the
   flash write and the boot procedures.

6. Copy the package to the Pluto. In `pluto-personalities/pluto-demo`:

   ```
   scp build/personality-pluto-demo_<version>_all.ipk root@192.168.2.1:/tmp/
   ```

### On the Pluto

Log in with `ssh root@192.168.2.1`.

| Task                           | Command                                                                        |
| ------------------------------ | ------------------------------------------------------------------------------ |
| Install or upgrade, RAM only   | `opkg install /tmp/personality-pluto-demo_<version>_all.ipk`                   |
| Install the same version again | `opkg install --force-reinstall /tmp/personality-pluto-demo_<version>_all.ipk` |
| Show the personalities         | `personality list`                                                             |
| Start or restart               | `personality start pluto-demo`                                                 |
| Show the state                 | `personality status`                                                           |
| Stop                           | `personality stop`                                                             |
| Remove from RAM                | `opkg remove personality-pluto-demo`                                           |
| Install and keep in flash      | `personality store /tmp/personality-pluto-demo_<version>_all.ipk`              |
| Remove from flash              | `personality unstore pluto-demo`                                               |
| Start at each boot             | `personality default pluto-demo`                                               |
| Start nothing at boot          | `personality default none`                                                     |

After `personality start`, `personality status` shows:

```
active:  pluto-demo 0.1.1
default: none
fpga:    operating
cpu1:    running
```

The package name is `personality-<name>`. The `personality` tool uses only
`<name>`.

`personality store` also upgrades and reinstalls. It replaces the stored
package. The Pluto installs all stored packages at each boot. It starts only
the default. `personality default` needs a stored package.

## Update a personality

| Change             | Do these steps again |
| ------------------ | -------------------- |
| PL design          | 1, 4, 6, install     |
| Zephyr application | 2, 4, 6, install     |
| Init script        | 4, 6, install        |

Increase `VERSION` for each release. During development, you can keep the
same version. `opkg install` refuses a package with the installed version.
Use `--force-reinstall`:

```
opkg install --force-reinstall /tmp/personality-pluto-demo_<version>_all.ipk
```

If the personality is active, `opkg` stops it before the upgrade or the
reinstallation. Start it again after the installation.

## Add a personality

1. Make a directory. The directory name is the personality name. Use only
   lowercase letters, digits, and `-`. Do not use `runtime`.
2. Add a `Makefile` with the line `include ../personality.mk`.
3. Copy `pluto-demo/personality.sh.example` and change the parameters.
4. Add the init scripts to `init/`.
5. Copy `personality.sh.example` to `personality.sh`. Run `make ipk`.
6. Add the personality to the table in "Repository layout".

## Reference

### `personality.sh`

The build sources this file with bash. It can use environment variables, its
own variables, and commands. The build stops if a command fails or if a
variable is not defined.

| Parameter     | Required | Function                                                             |
| ------------- | -------- | -------------------------------------------------------------------- |
| `VERSION`     | Yes      | Package version.                                                     |
| `DESCRIPTION` | Yes      | One line.                                                            |
| `CONTRACT`    | Yes      | Platform contract version that the personality needs, `MAJOR.MINOR`. |
| `FPGA_BIN`    | No       | Bitstream in `.bit.bin` format. A raw `.bit` file causes an error.   |
| `ZEPHYR_ELF`  | No       | CPU1 program.                                                        |
| `FIRMWARE`    | No       | More firmware files, separated by spaces.                            |

Set these parameters in the file. The build ignores environment variables
with these names. To make the paths configurable, use different variables, as
`PLUTO_HDL` and `ZEPHYR_WKS` in the example:

```
PLUTO_HDL=/work/pluto-hdl make ipk
```

`CONTRACT` agrees with the version of the `personality-runtime` package in the
Linux image. `opkg` refuses a personality that needs a newer minor version or
a different major version.

### Make targets

Run `make` in the personality directory.

| Target  | Function                                                              |
| ------- | --------------------------------------------------------------------- |
| `ipk`   | Makes the package. Default. Replaces a package with the same version. |
| `clean` | Removes the temporary directory `build/stage`. Keeps all packages.    |

To add steps, define a `stage-extra::` rule in the `Makefile`. It runs before
the packer. `$(STAGE)/firmware` contains the firmware files. `$(LOAD)` gives
the variables of `personality.sh` to one recipe line:

```make
include ../personality.mk

stage-extra::
	$(LOAD) echo "$$VERSION" > $(STAGE)/firmware/version.txt
```

### Package contents

| Source                  | Path on the Pluto                            |
| ----------------------- | -------------------------------------------- |
| `init/NN_<word>.sh`     | `/opt/personalities/<name>/NN_<word>.sh`     |
| Generated by `make ipk` | `/opt/personalities/<name>/personality.conf` |
| `FPGA_BIN`              | `/lib/firmware/<name>/fpga.bin`              |
| `ZEPHYR_ELF`            | `/lib/firmware/<name>/zephyr.elf`            |
| `FIRMWARE`              | `/lib/firmware/<name>/<file name>`           |

`personality.conf` contains only the name, version, contract version, and
description. The package does not contain `personality.sh` or local paths.

### Init scripts

- The name has the form `NN_<word>.sh`. `NN` is two digits and gives the order.
- `personality start` runs each script with `start`, in ascending order.
- `personality stop` runs each script with `stop`, in descending order.
- A script returns 0 on success. If a `start` fails, the tool runs `stop` for that script and the scripts before it.
- `$PERSONALITY_FW` is the firmware directory, relative to `/lib/firmware`.

```
. /usr/lib/personality/functions.sh

case $1 in
    start) fpga_load "$PERSONALITY_FW/fpga.bin" ;;
    stop)  fpga_load_default ;;
esac
```

For the script functions, the variables, and the package format, see section 9
of [Yocto_overview.md](https://github.com/cweave72/pluto-yocto-wks/blob/main/docs/Yocto_overview.md).

## Limits

- The root filesystem of the Pluto is in RAM. A reboot removes the files in `/tmp` and the personalities that are not in flash.
- `personality store` needs a Rev.B Pluto. The JTAG BOOT jumper on the ADALM-UARTJTAG blocks the flash. Remove it first.
- Only one personality is active at a time.
- Git does not contain `personality.sh`. When you release a version, set the same `VERSION` in `personality.sh.example`.
