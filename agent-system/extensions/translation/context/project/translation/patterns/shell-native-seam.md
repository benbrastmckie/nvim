# The Shell/Native Seam: A Derived-Type Cutover

The mechanism that makes a module-by-module port safe to do incrementally, rather than as one
big-bang rewrite, is a single typed list the compiler itself keeps honest.

## The Device

An `as const` tuple names every operation still served by the shell-backed implementation:

```typescript
export const SHELL_OPERATIONS = ["opA", "opB", "opC"] as const;
```

The shell-backed side's own type is *derived* from that list, not declared independently:

```typescript
type ShellKernel = Pick<Kernel, (typeof SHELL_OPERATIONS)[number]>;
```

Removing an operation's name from `SHELL_OPERATIONS` shrinks the derived type, so the shell-backed
implementation is no longer *permitted* to supply that operation -- the type-checker enforces
this for free, with no runtime check and no code review needed to catch a forgotten removal.

## Last-Part-Wins Composition

The full kernel is assembled by composing parts, where the composition rule takes each operation
from the last part that has it and throws if no part supplies one:

```typescript
const kernel = composeKernel(shellKernel(), nativeKernel());
```

Because the native part is listed last, as soon as an operation exists on the native side,
composition prefers it automatically -- removing the operation from `SHELL_OPERATIONS` is the
only edit needed at the composition site itself.

## The Five-Item Checklist for an Entry to Leave the List

An operation's name may be struck from `SHELL_OPERATIONS` only when all five hold:

1. A native function answering the operation exists in the native implementation module.
2. The composition call already includes that native part (ordered after the shell part).
3. A kernel-contract test holds the composed kernel and an in-memory reference implementation to
   the same answers for that operation.
4. The operation's reference cases (from the case list -- see the equivalence contract) are
   carried into the new module's own tests and listed in its README.
5. The shell-backed arm, its argument-parsing helper, and its tests are deleted **in the same
   commit** that strikes the name from the list.

Steps 1-3 make the swap safe (the type-checker enforces 1-2 structurally); step 5 makes it
irreversible (there is no shell fallback left to silently keep using); step 4 makes it auditable
(a later reader can find where every reference case now lives).

## Side-by-Side Running During Cutover

Keep one end-to-end acceptance path green throughout the whole port -- the same operation,
exercised first against the shell-backed kernel, then progressively against more native parts,
with the composition rule's last-part-wins behaviour making each swap a one-line change at the
composition site. This is the generalised form of a carried-cases test: cases originally
exercised against the shell-backed implementation, re-exercised unchanged against the native one
once it takes over.
