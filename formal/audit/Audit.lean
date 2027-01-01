import Lean
import RstV1
import CatalogueCheck
import CompareRunner

/-!
# Axiom audit

Reads the compiled project, not its source text, and prints every theorem with the
axioms it depends on. Fails if:

- anything depends on an axiom other than Lean's three standard ones. This covers
  `sorry`, which adds `sorryAx`, and `native_decide`, which adds an axiom that
  trusts Lean's compiler
- the project declares an axiom of its own
- a file in `RstV1/` was not loaded, and so would not be checked

Run from `formal/`: see `audit/README.md`.
-/

open Lean Elab Command

def standardAxioms : List Name := [`propext, `Classical.choice, `Quot.sound]

run_cmd do
  let env ← getEnv
  let ours (m : Name) := (`RstV1).isPrefixOf m || m == `CatalogueCheck || m == `CompareRunner
  let mut problems : Array String := #[]

  for entry in ← System.FilePath.readDir "RstV1" do
    if entry.path.extension == some "lean" then
      let module := `RstV1 ++ Name.mkSimple (entry.path.fileStem.getD "")
      unless env.header.moduleNames.contains module do
        problems := problems.push s!"not loaded: {module}"

  let mut declarations := 0
  let mut used : List Name := []
  let mut lines : Array (Nat × Nat × String) := #[]
  for (name, info) in env.constants.toList do
    let some index := env.getModuleIdxFor? name | continue
    unless ours env.header.moduleNames[index.toNat]! do continue
    declarations := declarations + 1
    if info matches .axiomInfo _ then problems := problems.push s!"custom axiom: {name}"
    let axioms := (← liftCoreM (collectAxioms name)).toList
    used := axioms.foldl (fun l a => if l.contains a then l else a :: l) used
    for a in axioms do
      unless standardAxioms.contains a do problems := problems.push s!"{name} depends on {a}"
    -- List the theorems written in the source, not those Lean generates.
    if info matches .thmInfo _ then
      if let some range ← liftCoreM (findDeclarationRanges? name) then
        unless name.isInternalDetail do
          let shown := standardAxioms.filter axioms.contains
          let text := if shown.isEmpty then "none" else ", ".intercalate (shown.map toString)
          lines := lines.push (index.toNat, range.range.pos.line, s!"{name}: {text}")

  let sorted := lines.qsort fun x y => x.1 < y.1 || (x.1 == y.1 && x.2.1 < y.2.1)
  let mut module := none
  for (index, _, text) in sorted do
    if module != some index then
      IO.println s!"\n{env.header.moduleNames[index]!}"
      module := some index
    IO.println s!"  {text}"
  IO.println s!"\nLean {Lean.versionString}"
  IO.println s!"theorems: {sorted.size}"
  IO.println s!"declarations checked, including generated ones: {declarations}"
  IO.println s!"axioms used: {", ".intercalate ((standardAxioms.filter used.contains).map toString)}"
  IO.println s!"problems: {problems.size}"
  for p in problems do IO.println s!"  {p}"
  unless problems.isEmpty do throwError "axiom audit failed"
