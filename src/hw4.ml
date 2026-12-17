(* Compiler Homework 4: Algorithm W for mini-ML, with destructive unification. *)

type typ =
  | Tint
  | Tarrow of typ * typ
  | Tproduct of typ * typ
  | Tvar of tvar

and tvar =
  { id : int;
    mutable def : typ option }

let rec pp_typ fmt = function
  | Tproduct (t1, t2) -> Format.fprintf fmt "%a *@ %a" pp_atom t1 pp_atom t2
  | Tarrow (t1, t2) -> Format.fprintf fmt "%a ->@ %a" pp_atom t1 pp_typ t2
  | (Tint | Tvar _) as t -> pp_atom fmt t

and pp_atom fmt = function
  | Tint -> Format.fprintf fmt "int"
  | Tvar v -> pp_tvar fmt v
  | (Tarrow _ | Tproduct _) as t -> Format.fprintf fmt "@[<1>(%a)@]" pp_typ t

and pp_tvar fmt = function
  | { def = None; id } -> Format.fprintf fmt "'%d" id
  | { def = Some t; id } -> Format.fprintf fmt "@[<1>('%d := %a)@]" id pp_typ t

module V = struct
  type t = tvar
  let compare v1 v2 = Stdlib.compare v1.id v2.id
  let equal v1 v2 = v1.id = v2.id
  let create = let r = ref 0 in fun () -> incr r; { id = !r; def = None }
end

(* 1. Normalization *)

let rec head t =
  match t with
  | Tvar { def = Some t'; _ } -> head t'
  | _ -> t

let rec canon t =
  match head t with
  | (Tint | Tvar _) as t' -> t'
  | Tarrow (t1, t2) -> Tarrow (canon t1, canon t2)
  | Tproduct (t1, t2) -> Tproduct (canon t1, canon t2)

(* 2. Unification *)

exception UnificationFailure of typ * typ

let unification_error t1 t2 = raise (UnificationFailure (canon t1, canon t2))

let rec occur v t =
  match head t with
  | Tint -> false
  | Tvar w -> V.equal v w
  | Tarrow (t1, t2) | Tproduct (t1, t2) -> occur v t1 || occur v t2

let rec unify t1 t2 =
  match head t1, head t2 with
  | Tint, Tint -> ()
  | Tvar v1, Tvar v2 when V.equal v1 v2 -> ()
  | Tvar v, t | t, Tvar v ->
      if occur v t then unification_error t1 t2;
      v.def <- Some t
  | Tarrow (a1, b1), Tarrow (a2, b2)
  | Tproduct (a1, b1), Tproduct (a2, b2) ->
      unify a1 a2;
      unify b1 b2
  | _ -> unification_error t1 t2

(* 3. Free variables *)

module Vset = Set.Make (V)

let rec fvars t =
  match head t with
  | Tint -> Vset.empty
  | Tvar v -> Vset.singleton v
  | Tarrow (t1, t2) | Tproduct (t1, t2) -> Vset.union (fvars t1) (fvars t2)

(* 4. Typing environment *)

type schema = { vars : Vset.t; typ : typ }

module Smap = Map.Make (String)

type env = { bindings : schema Smap.t; fvars : Vset.t }

let empty = { bindings = Smap.empty; fvars = Vset.empty }

let add x t env =
  { bindings = Smap.add x { vars = Vset.empty; typ = t } env.bindings;
    fvars = Vset.union (fvars t) env.fvars }

(* Some variables in env.fvars may have been defined since they were added. *)
let update_fvars s =
  Vset.fold (fun v acc -> Vset.union (fvars (Tvar v)) acc) s Vset.empty

let add_gen x t env =
  let env_fv = update_fvars env.fvars in
  let vars = Vset.diff (fvars t) env_fv in
  { bindings = Smap.add x { vars; typ = t } env.bindings;
    fvars = env_fv }

module Vmap = Map.Make (V)

let find x env =
  let s = Smap.find x env.bindings in
  let subst =
    Vset.fold (fun v m -> Vmap.add v (Tvar (V.create ())) m) s.vars Vmap.empty
  in
  let rec inst t =
    match head t with
    | Tint -> Tint
    | Tvar v as t' -> (try Vmap.find v subst with Not_found -> t')
    | Tarrow (t1, t2) -> Tarrow (inst t1, inst t2)
    | Tproduct (t1, t2) -> Tproduct (inst t1, inst t2)
  in
  inst s.typ

(* 5. Algorithm W *)

type expression =
  | Var of string
  | Const of int
  | Op of string
  | Fun of string * expression
  | App of expression * expression
  | Pair of expression * expression
  | Let of string * expression * expression

let rec w env e =
  match e with
  | Var x -> find x env
  | Const _ -> Tint
  | Op "+" -> Tarrow (Tproduct (Tint, Tint), Tint)
  | Op s -> failwith ("unknown operator " ^ s)
  | Fun (x, e1) ->
      let a = Tvar (V.create ()) in
      let t = w (add x a env) e1 in
      Tarrow (a, t)
  | App (e1, e2) ->
      let t1 = w env e1 in
      let t2 = w env e2 in
      let b = Tvar (V.create ()) in
      unify t1 (Tarrow (t2, b));
      b
  | Pair (e1, e2) ->
      let t1 = w env e1 in
      let t2 = w env e2 in
      Tproduct (t1, t2)
  | Let (x, e1, e2) ->
      let t1 = w env e1 in
      w (add_gen x t1 env) e2

let typeof e = canon (w empty e)
