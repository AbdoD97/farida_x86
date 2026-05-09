# x86 stealth patches

Rename Frida's well-known fingerprint strings so that simple memory
scans and thread-name probes used by anti-instrumentation checks miss
them. The renames are guarded by the `HAVE_I386` preprocessor symbol
in both C (`#if defined (HAVE_I386)`) and Vala (`#if HAVE_I386`), so
they only affect builds for the x86 family (32-bit `x86` and 64-bit
`x86_64`). ARM, ARM64, MIPS and RISC-V builds stay identical to
upstream.

## What changes

| Original                          | x86 build                | Where                                          |
| --------------------------------- | ------------------------ | ---------------------------------------------- |
| `g_set_prgname ("frida")`         | only set if unset, "g-task" | `frida-gum/gum/gum.c`                       |
| thread `"gum-js-loop"`            | `"g-pool"`               | `frida-gum/bindings/gumjs/gumscriptscheduler.c`|
| thread `"frida-gadget"`           | `"g-worker"`             | `frida-core/lib/gadget/gadget-glue.c`          |
| thread `"frida-gadget-tcp-%u"`    | `"g-tcp-%u"`             | `frida-core/lib/gadget/gadget.vala`            |
| thread `"frida-gadget-unix"`      | `"g-unix"`               | `frida-core/lib/gadget/gadget.vala`            |
| thread `"frida-agent-emulated"`   | `"g-emu"`                | `frida-core/lib/agent/agent.vala`              |
| `DEFAULT_CONTROL_PORT = 27042`    | `27049`                  | `frida-core/lib/base/socket.vala`              |
| `DEFAULT_CLUSTER_PORT = 27052`    | `27059`                  | `frida-core/lib/base/socket.vala`              |
| inject script name `"frida"`      | `"script"`               | `frida-core/inject/inject.vala`                |

The Vala preprocessor symbol `HAVE_I386` is plumbed through
`subprojects/frida-core/meson.build` for x86/x86_64 hosts (it was
previously only defined for the C side via `cdata`).

## Why these strings

Common Frida-detection routines look for any of:

- `/proc/self/task/*/comm` containing `gum-js-loop`, `frida-gadget`,
  `frida-agent-emulated` or similar.
- `g_get_prgname()` / `argv[0]` / `/proc/self/comm` returning `frida`.
- A listening TCP port `27042` (server) or `27052` (cluster).
- ASCII byte patterns `frida`, `FRIDA`, `frida-gadget`, `frida-agent`
  in the address space of the host process.

Renaming the runtime-emitted strings dodges the first three classes
without having to touch every upstream symbol or re-link the world.

## What this does NOT change

- The `"frida:rpc"` JSON tag emitted by the GumJS runtime
  (`bindings/gumjs/runtime/message-dispatcher.js`). That string is
  embedded in the JS runtime bundle which is shared across all
  architectures, so changing it would propagate beyond x86. If you
  want it gone for x86 too, also pre-process the JS at build time and
  rename `"frida:rpc"` in `lib/base/rpc.vala` accordingly (both ends
  must match).
- Exported symbol names like `frida_agent_main`, file names like
  `frida-agent.so` / `frida-gadget.so`, build asset names. Those are
  baked into the build/link pipeline and are best handled by relinking
  / renaming at packaging time.

## Apply

```sh
git submodule update --init subprojects/frida-core subprojects/frida-gum
patches/x86-stealth/apply.sh
```

`apply.sh` is idempotent — it checks whether the patch is already
applied (via `git apply --check --reverse`) before re-applying.
