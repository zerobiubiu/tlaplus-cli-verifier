-------------------------- MODULE SimpleWorkflow --------------------------
EXTENDS Naturals

VARIABLES state, retries
vars == << state, retries >>

States == {"READY", "EXECUTING", "VALIDATING", "DONE", "BLOCKED"}

Init ==
    /\ state = "READY"
    /\ retries = 0

Start ==
    /\ state = "READY"
    /\ state' = "EXECUTING"
    /\ UNCHANGED retries

Validate ==
    /\ state = "EXECUTING"
    /\ state' = "VALIDATING"
    /\ UNCHANGED retries

Finish ==
    /\ state = "VALIDATING"
    /\ state' = "DONE"
    /\ UNCHANGED retries

Retry ==
    /\ state = "VALIDATING"
    /\ retries < 2
    /\ state' = "EXECUTING"
    /\ retries' = retries + 1

Block ==
    /\ state = "VALIDATING"
    /\ retries = 2
    /\ state' = "BLOCKED"
    /\ UNCHANGED retries

Next == Start \/ Validate \/ Finish \/ Retry \/ Block
Spec == Init /\ [][Next]_vars

TypeOK == state \in States /\ retries \in 0..2
TerminalRetryBound == state \in {"DONE", "BLOCKED"} => retries <= 2

=============================================================================
