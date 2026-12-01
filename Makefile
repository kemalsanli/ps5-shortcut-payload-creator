# PS5 Shortcut Payload Creator
#
#   make URL=https://example.com/ TITLE_NAME="Example" TITLE_ID=EXMP00001
#   make send PS5_HOST=192.168.1.50      # send the payload to elfldr (port 9021)
#
# Needs the PS5 Payload SDK (PS5_PAYLOAD_SDK) and LLVM's clang and lld on PATH.
# See README.md.

ifdef PS5_PAYLOAD_SDK
    include $(PS5_PAYLOAD_SDK)/toolchain/prospero.mk
else
    $(error PS5_PAYLOAD_SDK is undefined, see README.md)
endif

# What the tile opens and how it looks
URL        ?=
TITLE_NAME ?= Shortcut
TITLE_ID   ?= SHRT00001
ICON       ?= assets/icon0.png

ELF      ?= shortcut.elf
BUILD    := build
PS5_HOST ?= ps5
PS5_PORT ?= 9021

CFLAGS  := -Wall -Werror -O2 -I$(BUILD)
# Content-derived build ID: the same inputs always give the same ELF
LDFLAGS := -Wl,--build-id=md5
# Keep these libraries: adding a kernel library (e.g. -lkernel_sys) makes the
# SDK drop its default libkernel_web and the payload crashes before main.
LDADD   := -lSceIpmi -lSceAppInstUtil

all: $(ELF)

# Values reach the shell through the environment, so any character is safe
# there; only " and \ are refused because they would break the JSON.
$(BUILD)/config.h $(BUILD)/param.json: export SC_URL := $(URL)
$(BUILD)/config.h $(BUILD)/param.json: export SC_TITLE_NAME := $(TITLE_NAME)
$(BUILD)/config.h $(BUILD)/param.json: export SC_TITLE_ID := $(TITLE_ID)
$(BUILD)/config.h $(BUILD)/param.json: export SC_ICON := $(ICON)

# Regenerated on every build, so changed variables always take effect
$(BUILD)/config.h $(BUILD)/param.json: FORCE
	@$(if $(findstring ",$(TITLE_NAME)$(URL))$(findstring \,$(TITLE_NAME)$(URL)),\
	  echo "error: TITLE_NAME and URL cannot contain double quotes or backslashes"; exit 1,true)
	@test -n "$$SC_URL" || { echo "error: set URL, e.g. make URL=https://example.com/"; exit 1; }
	@echo "$$SC_TITLE_ID" | grep -Eq '^[A-Z]{4}[0-9]{5}$$' || \
	  { echo "error: TITLE_ID must be 4 capital letters and 5 digits, e.g. EXMP00001"; exit 1; }
	@test -f "$$SC_ICON" || { echo "error: ICON not found: $$SC_ICON"; exit 1; }
	@mkdir -p $(BUILD)
	@printf '{\n    "titleId": "%s",\n    "applicationCategoryType": 65536,\n    "deeplinkUri": "%s",\n    "localizedParameters": {\n        "defaultLanguage": "en-US",\n        "en-US": {\n            "titleName": "%s"\n        }\n    }\n}\n' \
	  "$$SC_TITLE_ID" "$$SC_URL" "$$SC_TITLE_NAME" > $(BUILD)/param.json
	@printf '#define TITLE_ID "%s"\n#define TITLE_NAME "%s"\n#define PARAM_FILE "%s"\n#define ICON_FILE "%s"\n' \
	  "$$SC_TITLE_ID" "$$SC_TITLE_NAME" '$(BUILD)/param.json' "$$SC_ICON" > $(BUILD)/config.h

$(ELF): src/main.c $(BUILD)/config.h $(BUILD)/param.json
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ src/main.c $(LDADD)
	$(STRIP) $@
	@echo "built $@ for $(TITLE_ID)"

# Sends the ELF built by the last `make`; it does not rebuild.
send:
	@test -f $(ELF) || { echo "error: no $(ELF) yet, run make with URL=... first"; exit 1; }
	$(PS5_DEPLOY) -h $(PS5_HOST) -p $(PS5_PORT) $(ELF)

clean:
	rm -rf $(BUILD) $(ELF)

FORCE:

.PHONY: all send clean FORCE
