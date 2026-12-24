---------------------------- MODULE cleaner ----------------------------
EXTENDS Naturals, FiniteSets

CONSTANTS Paths, Safe, Roots

VARIABLES phase, planned, validated, confirmed, deleted

vars == <<phase, planned, validated, confirmed, deleted>>

Phases == {"SCAN", "PLAN", "CONFIRM", "DELETE", "DRYRUN", "DONE", "ABORTED"}

TypeOK ==
    /\ phase \in Phases
    /\ planned \subseteq Paths
    /\ validated \subseteq planned
    /\ confirmed \in BOOLEAN
    /\ deleted \subseteq Paths

Init ==
    /\ phase = "SCAN"
    /\ planned = {}
    /\ validated = {}
    /\ confirmed = FALSE
    /\ deleted = {}

(* scan_category: enumerate candidates; no mutation *)
Scan(p) ==
    /\ phase = "SCAN"
    /\ p \in Paths
    /\ p \notin planned
    /\ planned' = planned \cup {p}
    /\ UNCHANGED <<phase, validated, confirmed, deleted>>

EndScan ==
    /\ phase = "SCAN"
    /\ phase' = "PLAN"
    /\ UNCHANGED <<planned, validated, confirmed, deleted>>

(* validate_candidate: only allow-listed paths enter the approved plan *)
Validate(p) ==
    /\ phase = "PLAN"
    /\ p \in planned
    /\ p \notin validated
    /\ p \in Safe
    /\ p \notin Roots
    /\ validated' = validated \cup {p}
    /\ UNCHANGED <<phase, planned, confirmed, deleted>>

Refuse(p) ==
    /\ phase = "PLAN"
    /\ p \in planned
    /\ (p \notin Safe \/ p \in Roots)
    /\ UNCHANGED <<phase, planned, validated, confirmed, deleted>>

EndPlan ==
    /\ phase = "PLAN"
    /\ phase' = "CONFIRM"
    /\ UNCHANGED <<planned, validated, confirmed, deleted>>

(* dry-run preview: same plan, no confirmation, no deletion *)
DryRun ==
    /\ phase = "CONFIRM"
    /\ phase' = "DRYRUN"
    /\ UNCHANGED <<planned, validated, confirmed, deleted>>

(* interactive confirmation / --yes *)
Confirm ==
    /\ phase = "CONFIRM"
    /\ phase' = "DELETE"
    /\ confirmed' = TRUE
    /\ UNCHANGED <<planned, validated, deleted>>

Cancel ==
    /\ phase \in {"SCAN", "PLAN", "CONFIRM"}
    /\ phase' = "ABORTED"
    /\ UNCHANGED <<planned, validated, confirmed, deleted>>

(* remove_path / the single deletion funnel: re-validates against the
   allow-list at the moment of deletion *)
Delete(p) ==
    /\ phase = "DELETE"
    /\ confirmed = TRUE
    /\ p \in validated
    /\ p \in Safe
    /\ p \notin Roots
    /\ p \notin deleted
    /\ deleted' = deleted \cup {p}
    /\ UNCHANGED <<phase, planned, validated, confirmed>>

EndDelete ==
    /\ phase = "DELETE"
    /\ phase' = "DONE"
    /\ UNCHANGED <<planned, validated, confirmed, deleted>>

Next ==
    \/ \E p \in Paths : Scan(p)
    \/ EndScan
    \/ \E p \in Paths : Validate(p)
    \/ \E p \in Paths : Refuse(p)
    \/ EndPlan
    \/ DryRun
    \/ Confirm
    \/ Cancel
    \/ \E p \in Paths : Delete(p)
    \/ EndDelete

Spec == Init /\ [][Next]_vars

(* Invariants: nothing outside the allow-list or the declared roots is ever
   deleted; dry-run and unconfirmed plans never delete. *)
OnlyAllowListedDeleted == deleted \subseteq Safe
RootsNeverDeleted == deleted \cap Roots = {}
DryRunNeverDeletes == phase = "DRYRUN" => deleted = {}
UnconfirmedNeverDeletes == confirmed = FALSE => deleted = {}

======================================================================
