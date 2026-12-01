# PS5 Shortcut Payload Creator

Build a small PS5 payload that adds a tile to the **Media** tab of a
jailbroken PS5. Selecting the tile opens a web page of your choice in the
console's browser.

Useful for anything you open in the PS5 browser again and again: a payload
host, a self-hosted dashboard, or a web UI on your network such as Payload
Manager's.

```sh
make URL=https://example.com/ TITLE_NAME="Example" TITLE_ID=EXMP00001
make send PS5_HOST=192.168.1.50
```

- First run: the tile is added and the console shows *"Example was added to Media"*.
- Later runs: nothing is duplicated; you get *"Example is in Media"*.
- Deleted the tile? Deleting it usually removes its files too, and the next
  run adds it again; if the files stayed, the next run puts the tile back.
- Changed name, URL or icon: the files are rewritten and the tile is updated
  in place (*"Example in Media was updated"*; tested with a name change).

## How it works

A tile like this needs only a title directory with a `param.json` and an icon:

```
/user/app/<TITLE_ID>/sce_sys/param.json
/user/app/<TITLE_ID>/sce_sys/icon0.png
```

`param.json` is generated at build time:

```json
{
    "titleId": "EXMP00001",
    "applicationCategoryType": 65536,
    "deeplinkUri": "https://example.com/",
    "localizedParameters": {
        "defaultLanguage": "en-US",
        "en-US": { "titleName": "Example" }
    }
}
```

- `applicationCategoryType: 65536` places the tile in the **Media** tab.
- `deeplinkUri` is what the system browser opens when the tile is selected.

The payload compares those two files with the ones built into it, writes
them only when they differ, and then registers the title with
`sceAppInstUtilAppInstallTitleDir`. That function is resolved at run time by
its NID (`Wudg3Xe3heE`) because not every firmware exports it. When it cannot
be resolved, `sceAppInstUtilAppInstallAll` is used instead, as in ftpsrv and
Payload Manager. That fallback registers every title directory under
`/user/app`, not only this one, and has not been tested on a console; the
kernel log says which path ran. On the tested firmware, registering a title
that is already installed returns 0 and does not add a second tile.

Status messages appear as PS5 notifications and in the kernel log
(prefix `[shortcut]`), which you can read with
[klogsrv](https://github.com/ps5-payload-dev/klogsrv).

## Requirements

- A jailbroken PS5 with an ELF loader listening on port 9021, such as
  [elfldr](https://github.com/ps5-payload-dev/elfldr) (started by most
  jailbreak hosts), etaHEN or
  [Payload Manager](https://github.com/itsPLK/ps5-payload-manager).
- The [PS5 Payload SDK](https://github.com/ps5-payload-dev/sdk) and its
  prerequisites (bash, clang, lld). The SDK's README is the reference; in short:

  **Debian / Ubuntu**
  ```sh
  sudo apt-get install bash clang-18 lld-18 make wget unzip
  ```

  **Fedora**
  ```sh
  sudo dnf install bash llvm-devel clang lld make wget unzip
  ```

  **macOS** (Homebrew)
  ```sh
  brew install llvm@18 wget
  export LLVM_CONFIG=/opt/homebrew/opt/llvm@18/bin/llvm-config
  ```

  **Windows**: use WSL with Ubuntu and follow the Debian / Ubuntu steps.

  Then install the prebuilt SDK and point `PS5_PAYLOAD_SDK` at it:
  ```sh
  wget https://github.com/ps5-payload-dev/sdk/releases/latest/download/ps5-payload-sdk.zip
  sudo unzip -d /opt ps5-payload-sdk.zip
  export PS5_PAYLOAD_SDK=/opt/ps5-payload-sdk
  ```

  `make send` also needs `socat` (`apt-get install socat`, `brew install socat`).

  Check the setup with the SDK's own sample, copied out of the read-only
  install: `cp -r $PS5_PAYLOAD_SDK/samples/hello_world /tmp/ && make -C /tmp/hello_world`.

Tested on a PS5 with firmware 4.03, using the elfldr started by
[UMTX2](https://github.com/kemalsanli/umtx2) and SDK v0.50. Other firmware
versions are untested.

## Build

| Variable     | Default            | Meaning |
|--------------|--------------------|---------|
| `URL`        | (required)         | Page the tile opens |
| `TITLE_NAME` | `Shortcut`         | Name under the tile and in notifications |
| `TITLE_ID`   | `SHRT00001`        | 4 capital letters + 5 digits, unique per shortcut |
| `ICON`       | `assets/icon0.png` | 512×512 PNG (the size is not checked) |
| `ELF`        | `shortcut.elf`     | Output file |

```sh
make URL=http://192.168.1.10:8080/ TITLE_NAME="Home Server" TITLE_ID=HOME00001 ICON=my-icon.png
```

Every shortcut needs its own `TITLE_ID`; building twice with the same ID
updates the same tile. Avoid IDs of real titles and of other homebrew (for
example `PLDM00001` is Payload Manager). `TITLE_NAME` and `URL` cannot
contain `"` or `\`.

The build is reproducible: the same inputs give a byte-identical ELF with the
same SDK and clang version.

## Send it to the console

```sh
make send PS5_HOST=192.168.1.50                    # uses the SDK's deploy script
socat -u FILE:shortcut.elf TCP:192.168.1.50:9021   # or any tool that streams a file to port 9021
```

Payload Manager can also store the ELF and run it from its UI.

## Removing a shortcut

Delete the tile from the PS5 home screen like any other app. This also
removes `/user/app/<TITLE_ID>`.

## Troubleshooting

- **No notification at all**: the payload did not start. Check that the ELF
  loader is running and read the kernel log. If you changed the link flags,
  see the note above `LDADD` in the Makefile.
- **"... could not add to Media (0x...)"**: the install service refused the
  title; the error code is the one returned by the install call.

## Credits

- **John Törnblom**: the [PS5 Payload SDK](https://github.com/ps5-payload-dev/sdk),
  and [ftpsrv](https://github.com/ps5-payload-dev/ftpsrv), whose `install-ps5.c`
  introduced installing a home screen app from a payload. The install approach
  here comes from it.
- **itsPLK**: [Payload Manager](https://github.com/itsPLK/ps5-payload-manager),
  whose `app_installer.c` showed the Media category and comparing the installed
  files before rewriting them; this project follows both.
- The default icon is original artwork made for this project.

Built while adding the "Add UMTX2 to Media" button to
[UMTX2](https://github.com/kemalsanli/umtx2).

## License

GPL-3.0-or-later, see [LICENSE](LICENSE), like the projects it builds on.
Payloads built with this repository link the PS5 Payload SDK, which is
GPL-3.0-or-later as well.
