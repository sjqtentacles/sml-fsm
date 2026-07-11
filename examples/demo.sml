(* demo.sml - a data-driven traffic-light FSM, a Mealy toggle machine with
   emitted outputs, and a behavior tree with time-gated decorators.
   Deterministic: fixed inputs and logical time, no wall clock, no
   randomness. Identical output on every run and both compilers. *)

structure F  = FSM
structure M  = MealyFSM
structure BT = BehaviorTree

fun ss xs = String.concatWith "," xs

val () = print "FSM demo\n"

(* ---- data-driven traffic light ---- *)
val table = [("Red", "Go", "Green"), ("Green", "Caution", "Yellow"), ("Yellow", "Stop", "Red")]
val fsm0 = F.makeTable ["Red", "Green", "Yellow"] "Red" table
val fsm1 = F.send fsm0 "Go"
val fsm2 = F.send fsm1 "Caution"
val () = print ("current after Go, Caution   = " ^ F.current fsm2 ^ "\n")
val () = print ("history                      = [" ^ ss (F.history fsm2) ^ "]\n")
val () = print ("canSend Caution again?       = " ^ Bool.toString (F.canSend fsm2 "Caution") ^ "\n")
val () = print ("accepts [Yellow]?            = " ^ Bool.toString (F.accepts fsm2 ["Yellow"]) ^ "\n")
val () = print ("run [Go,Caution] into [Yellow] from initial = "
                ^ Bool.toString (F.run fsm0 ["Go", "Caution"] ["Yellow"]) ^ "\n")
val () = print ("validate (should be well-formed) = [" ^ ss (F.validate fsm2) ^ "]\n")
val () = print ("reachableStates from Yellow  = [" ^ ss (F.reachableStates fsm2) ^ "]\n")

val fsm3 = F.setHistoryLimit fsm2 2
val () = print ("history after setHistoryLimit 2 = [" ^ ss (F.history fsm3) ^ "]\n")
val () = print ("current after reset          = " ^ F.current (F.reset fsm2) ^ "\n")
val () = print ("current after rewind          = "
                ^ (case F.rewind fsm2 of NONE => "NONE" | SOME m => F.current m) ^ "\n")

(* ---- Mealy machine: a toggle that emits a message on each press ---- *)
fun toggleStep "Off" "press" = SOME ("On", "turned on")
  | toggleStep "On" "press" = SOME ("Off", "turned off")
  | toggleStep _ _ = NONE
val m0 = M.make ["Off", "On"] "Off" toggleStep
val (m1, out1) = M.step m0 "press"
val () = print ("Mealy step 1: state=" ^ M.current m1 ^ " output="
                ^ (case out1 of NONE => "none" | SOME s => s) ^ "\n")
val (mEnd, outs) = M.run m0 ["press", "press", "press"]
val () = print ("Mealy run 3x press: final state=" ^ M.current mEnd
                ^ " outputs=[" ^ ss outs ^ "]\n")

(* ---- Behavior tree: sequence/selector/invert and time-gated decorators ---- *)
fun resultToString BT.Success = "Success"
  | resultToString BT.Failure = "Failure"
  | resultToString BT.Running = "Running"

val succeed = BT.action (fn (_ : real) => BT.Success)
val fail    = BT.action (fn (_ : real) => BT.Failure)
val () = print ("sequence [succeed,fail] -> " ^ resultToString (BT.tick (BT.sequence [succeed, fail]) 0.0) ^ "\n")
val () = print ("selector [fail,succeed] -> " ^ resultToString (BT.tick (BT.selector [fail, succeed]) 0.0) ^ "\n")
val () = print ("invert fail              -> " ^ resultToString (BT.tick (BT.invert fail) 0.0) ^ "\n")

fun getTime (t : real) = t
val cooled = BT.cooldown getTime 0.0 5.0 succeed  (* lastFire=0, period=5 *)
val () = print ("cooldown at t=2 (too soon)  -> " ^ resultToString (BT.tick cooled 2.0) ^ "\n")
val () = print ("cooldown at t=6 (elapsed)   -> " ^ resultToString (BT.tick cooled 6.0) ^ "\n")

val timed = BT.timeout getTime 0.0 5.0 succeed    (* startTime=0, limit=5 *)
val () = print ("timeout at t=2 (within)     -> " ^ resultToString (BT.tick timed 2.0) ^ "\n")
val () = print ("timeout at t=6 (expired)    -> " ^ resultToString (BT.tick timed 6.0) ^ "\n")
