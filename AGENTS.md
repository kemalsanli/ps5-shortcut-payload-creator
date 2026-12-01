# AGENTS.md

Guide for an AI agent that builds a shortcut payload for a user. `README.md`
explains the project; this file is the procedure.

## Build a shortcut

1. Collect the inputs from the user: the URL the tile opens, the name
   under the tile, and optionally a 512×512 PNG icon. Choose a `TITLE_ID` of
   4 capital letters and 5 digits; ask the user which IDs they already use
   (reuse the same ID to update an existing shortcut).
2. Check the toolchain. `PS5_PAYLOAD_SDK` must point at the PS5 Payload
   SDK, and its sample must build:
   `cp -r "$PS5_PAYLOAD_SDK/samples/hello_world" /tmp/ && make -C /tmp/hello_world`.
   If it fails, set up the prerequisites from the README before going on.
3. Build:
   ```sh
   make URL=<url> TITLE_NAME="<name>" TITLE_ID=<ID> [ICON=<png>]
   ```
   Done when `shortcut.elf` exists and `build/param.json` shows the intended
   `titleId`, `deeplinkUri` and `titleName`.
4. Deliver. Either hand `shortcut.elf` to the user, or, when they ask you
   to and their console runs an ELF loader, send it:
   `make send PS5_HOST=<console ip>` (needs `socat`; it sends the last build).
   Done when the console shows *"<name> was added to Media"* (or
   *"... is in Media"* / *"... was updated"* on a repeat run).

## Rules

- Keep `LDADD` and the compiler flags in the `Makefile` as they are; the
  comment above `LDADD` says why.
- `TITLE_NAME` and `URL` go into JSON unescaped; the Makefile rejects `"` and
  `\`. Pick a different spelling rather than working around the check.
- The payload writes only to `/user/app/<TITLE_ID>/`. Leave other title IDs
  alone, including `PLDM00001` (Payload Manager).

## Diagnose

The payload logs each step to the kernel log with the prefix `[shortcut]`:
whether the app directory existed, whether its files matched, which install
path ran, and its return code. Read it with klogsrv (port 3232)
while sending the payload.
