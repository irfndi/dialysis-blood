/-
  Lean 4 model of Dialysis's path validator and root-containment rules.

  Paths are modeled as lists of components (e.g. ["/", "home", "u", ".cache"]).
  The validator accepts a candidate only when it is absolute, contains no
  `.`/`..` component, and is a strict descendant of at least one declared
  allow-listed root.  We prove:
    * acceptance implies strict containment under a declared root;
    * normalizing an accepted path does not move it outside its root;
    * roots themselves and parent-escaping paths are rejected.
-/
import Init

namespace Dialysis

abbrev Path := List String

def isAbsolute (p : Path) : Bool := p.head? == some "/"

def isRelativeComp (c : String) : Bool := c == ".." || c == "."

def noRelative (p : Path) : Bool := p.all (fun c => !isRelativeComp c)

def dropPrefix (root p : Path) : Option Path :=
  if p.take root.length == root then some (p.drop root.length) else none

def isStrictDescendant (root p : Path) : Bool :=
  match dropPrefix root p with
  | some rest => !rest.isEmpty
  | none => false

def underAnyRoot (roots : List Path) (p : Path) : Bool :=
  roots.any (fun r => isStrictDescendant r p)

/-- The validator's allow-list funnel: absolute, no relative components,
strictly under a declared root. -/
def accepts (roots : List Path) (p : Path) : Bool :=
  isAbsolute p && noRelative p && underAnyRoot roots p

/-- Normalization drops `.`, pops on `..`, and keeps ordinary components. -/
def step (acc : Path) (c : String) : Path :=
  if c == "." then acc
  else if c == ".." then acc.dropLast
  else acc ++ [c]

def normalize (p : Path) : Path := p.foldl step []

theorem dropPrefix_eq {root p : Path} {rest : Path}
    (h : dropPrefix root p = some rest) : p = root ++ rest := by
  unfold dropPrefix at h
  split at h
  · rename_i hpre
    injection h with hrest
    subst hrest
    have htake : p.take root.length = root := by
      simpa using hpre
    have := List.take_append_drop root.length p
    rw [htake] at this
    exact this.symm
  · simp at h

theorem isStrictDescendant_sound {root p : Path}
    (h : isStrictDescendant root p = true) :
    ∃ rest : Path, rest ≠ [] ∧ p = root ++ rest := by
  unfold isStrictDescendant at h
  split at h
  · rename_i rest hdrop
    refine ⟨rest, ?_, dropPrefix_eq hdrop⟩
    intro hempty
    subst hempty
    simp at h
  · simp at h

theorem underAnyRoot_sound {roots : List Path} {p : Path}
    (h : underAnyRoot roots p = true) :
    ∃ r ∈ roots, isStrictDescendant r p = true := by
  unfold underAnyRoot at h
  exact List.any_eq_true.mp h

theorem accepts_under_root {roots : List Path} {p : Path}
    (h : accepts roots p = true) :
    ∃ r ∈ roots, ∃ rest : Path, rest ≠ [] ∧ p = r ++ rest := by
  unfold accepts at h
  simp only [Bool.and_eq_true] at h
  obtain ⟨⟨_, _⟩, hunder⟩ := h
  obtain ⟨r, hr, hdesc⟩ := underAnyRoot_sound hunder
  obtain ⟨rest, hne, hp⟩ := isStrictDescendant_sound hdesc
  exact ⟨r, hr, rest, hne, hp⟩

theorem strictDescendant_irrefl (r : Path) : isStrictDescendant r r = false := by
  unfold isStrictDescendant dropPrefix
  simp

theorem noRelative_cons {c : String} {cs : Path}
    (h : noRelative (c :: cs) = true) :
    isRelativeComp c = false ∧ noRelative cs = true := by
  unfold noRelative at h
  simp only [List.all_cons, Bool.and_eq_true, Bool.not_eq_true'] at h
  exact h

theorem foldl_step_append (p : Path) :
    ∀ acc : Path, noRelative p = true →
      p.foldl step acc = acc ++ p := by
  induction p with
  | nil =>
      intro acc _
      simp [List.foldl]
  | cons c cs ih =>
      intro acc hp
      obtain ⟨hc, hcs⟩ := noRelative_cons hp
      have hnotdot : (c == ".") = false := by
        unfold isRelativeComp at hc
        simp only [Bool.or_eq_false_iff] at hc
        exact hc.2
      have hnotdotdot : (c == "..") = false := by
        unfold isRelativeComp at hc
        simp only [Bool.or_eq_false_iff] at hc
        exact hc.1
      simp only [List.foldl_cons, step, hnotdot, hnotdotdot, Bool.false_eq_true, ↓reduceIte]
      rw [ih (acc ++ [c]) hcs]
      simp [List.append_assoc]

theorem normalize_of_noRelative {p : Path} (h : noRelative p = true) :
    normalize p = p := by
  unfold normalize
  have := foldl_step_append p [] h
  simpa using this

/-- The invariant we rely on: an accepted deletion path still lies strictly
under its declared allow-listed root after normalization. -/
theorem accepted_stays_under_root {roots : List Path} {p : Path}
    (h : accepts roots p = true) :
    ∃ r ∈ roots, ∃ rest : Path, rest ≠ [] ∧ normalize p = r ++ rest := by
  obtain ⟨r, hr, rest, hne, hp⟩ := accepts_under_root h
  have hnorel : noRelative p = true := by
    unfold accepts at h
    simp only [Bool.and_eq_true] at h
    exact h.1.2
  refine ⟨r, hr, rest, hne, ?_⟩
  rw [normalize_of_noRelative hnorel, hp]

theorem noRelative_append_parent (r : Path) :
    noRelative (r ++ [".."]) = false := by
  unfold noRelative
  rw [List.all_append]
  simp [isRelativeComp]

/-- A parent-escape component is rejected by the allow-list funnel. -/
theorem parent_escape_rejected (roots : List Path) (r : Path) :
    accepts roots (r ++ [".."]) = false := by
  unfold accepts
  simp [noRelative_append_parent]

/-- The declared root itself is never a valid deletion target. -/
theorem root_itself_rejected (root : Path) :
    accepts [root] root = false := by
  unfold accepts underAnyRoot isStrictDescendant dropPrefix
  simp

end Dialysis
