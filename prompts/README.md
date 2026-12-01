# AI Agent Prompts — Replicate This Methodical Hackintosh Build

Building an AMD Ryzen + NVIDIA RTX macOS 15 Sequoia dual-boot Hackintosh with an AI coding agent is fast and safe **only when the agent obeys strict engineering discipline**: read-only hardware audits first, byte-size disk verification locks before touching any partition, single-variable OpenCore EFI changes per reboot, mandatory `plutil -lint` + zipped backups, and explicit MUX vs MUX-less branching.

Pick the prompt tailored to your AI agent below:

| AI Agent / Tool | Prompt File | How to Use |
|---|---|---|
| **Claude Code / Claude** | [`PROMPT-CLAUDE.md`](PROMPT-CLAUDE.md) | Paste as your opening prompt, or save as `CLAUDE.md` in your project folder |
| **OpenAI Codex CLI** | [`PROMPT-CODEX.md`](PROMPT-CODEX.md) | Save as `AGENTS.md` in your repo root or paste as your session starter prompt |
| **Google Antigravity (`agy` / IDE)** | [`PROMPT-ANTIGRAVITY.md`](PROMPT-ANTIGRAVITY.md) | Paste directly into a new Antigravity conversation (supports `/plan` & live checklists) |
| **Cursor, Windsurf, Cline, Gemini CLI, etc.** | [`PROMPT-GENERIC.md`](PROMPT-GENERIC.md) | Universal copy-paste prompt for any LLM or IDE agent |

---

## Before Pasting Any Prompt

1. Run the read-only hardware audit in [`docs/HARDWARE-CHECKLIST.md`](../docs/HARDWARE-CHECKLIST.md) from Windows PowerShell.
2. Fill in the **`[FILL YOUR HARDWARE SPEC]`** placeholders at the top of your chosen prompt file (CPU model & physical core count, NVIDIA GPU model, **MUX vs MUX-less**, Wi-Fi/BT IDs, Audio codec, and your disk sizes).
3. Clone or download this repository locally so your AI agent can directly inspect `efi-template/`, `patches/`, and `scripts/` without guessing!

---

## The 7 Safety Rules Baked Into Every Prompt (`R1`–`R7`)

- **R1 (Disk Byte-Size Lock):** Never run `diskutil erase*`, `asr`, or mount/modify an EFI partition without verifying the target disk's exact model and total byte size first.
- **R2 (Explicit Destructive Confirmation):** Always require an explicit human confirmation phrase (including disk identifier and GB size) before formatting or shrinking any drive.
- **R3 (Windows ESP Protection):** Never delete or overwrite `EFI/Microsoft/Boot/bootmgfw.efi`; always create a verified ZIP backup of the Windows ESP first.
- **R4 (Backup + Lint Before Reboot):** Zip the working EFI before every edit and run `plutil -lint` after every `config.plist` edit.
- **R5 (Single Logical Change Per Reboot):** Change only ONE logical subsystem per reboot (Audio OR GPU OR Wi-Fi OR BT) so any boot issue is 100% isolated.
- **R6 (Zero OCLP / Sealed SSV):** Keep macOS 15 Sequoia's Sealed System Volume (`Sealed: Yes`) intact — never suggest OCLP root patches for Wi-Fi or GPU.
- **R7 (Running Changelog):** Record every verified change, SHA-256 hash, and test result in a persistent `install-log.md`.
