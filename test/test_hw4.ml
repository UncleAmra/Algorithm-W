(* Tests from the homework sheet, grouped by section. *)

open Hw4

let section name f =
  f ();
  Printf.printf "[ok] %s\n" name

let cant_unify ty1 ty2 =
  try unify ty1 ty2; false with UnificationFailure _ -> true

let cant_type e =
  try ignore (typeof e); false with UnificationFailure _ -> true

let test_normalization () =
  let a = V.create () in
  let b = V.create () in
  let ta = Tvar a in
  let tb = Tvar b in
  assert (head ta == ta);
  assert (head tb == tb);
  let ty = Tarrow (ta, tb) in
  a.def <- Some tb;
  assert (head ta == tb);
  assert (head tb == tb);
  b.def <- Some Tint;
  assert (head ta = Tint);
  assert (head tb = Tint);
  assert (canon ta = Tint);
  assert (canon tb = Tint);
  assert (canon ty = Tarrow (Tint, Tint))

let test_unification () =
  let a = V.create () in
  let b = V.create () in
  let ta = Tvar a in
  let tb = Tvar b in
  assert (occur a ta);
  assert (occur b tb);
  assert (not (occur a tb));
  let ty = Tarrow (ta, tb) in
  assert (occur a ty);
  assert (occur b ty);
  unify ty (Tarrow (Tint, Tint));
  assert (canon ta = Tint);
  assert (canon ty = Tarrow (Tint, Tint));
  let c = V.create () in
  let tc = Tvar c in
  unify tc ty;
  assert (canon tc = Tarrow (Tint, Tint))

let test_unification_failures () =
  assert (cant_unify Tint (Tarrow (Tint, Tint)));
  assert (cant_unify Tint (Tproduct (Tint, Tint)));
  let a = V.create () in
  let ta = Tvar a in
  unify ta (Tarrow (Tint, Tint));
  assert (cant_unify ta Tint)

let test_fvars () =
  assert (Vset.is_empty (fvars (Tarrow (Tint, Tint))));
  let a = V.create () in
  let ta = Tvar a in
  let ty = Tarrow (ta, ta) in
  assert (Vset.equal (fvars ty) (Vset.singleton a));
  unify ty (Tarrow (Tint, Tint));
  assert (Vset.is_empty (fvars ty))

(* Not on the sheet: section 4 is otherwise only tested through w. *)
let test_env () =
  let a = V.create () in
  let ta = Tvar a in
  let env = add "x" ta empty in
  assert (find "x" env == ta);
  let env = add_gen "id" (Tarrow (ta, ta)) env in
  assert (find "id" env = Tarrow (ta, ta));
  let b = V.create () in
  let tb = Tvar b in
  let env = add_gen "id2" (Tarrow (tb, tb)) env in
  (match find "id2" env with
   | Tarrow (Tvar v1, Tvar v2) ->
       assert (V.equal v1 v2);
       assert (not (V.equal v1 b))
   | _ -> assert false)

let plus a b = App (Op "+", Pair (a, b))
let id_fun = Fun ("x", Var "x")

let test_w_positive () =
  assert (typeof (Const 1) = Tint);

  assert (match typeof id_fun with
          | Tarrow (Tvar v1, Tvar v2) -> V.equal v1 v2
          | _ -> false);

  assert (typeof (Fun ("x", plus (Var "x") (Const 1))) = Tarrow (Tint, Tint));

  assert (typeof (Fun ("x", plus (Var "x") (Var "x"))) = Tarrow (Tint, Tint));

  assert (typeof (Let ("x", Const 1, plus (Var "x") (Var "x"))) = Tint);

  assert (typeof (Let ("id", id_fun, App (Var "id", Const 1))) = Tint);

  assert (typeof (Let ("id", id_fun, App (App (Var "id", Var "id"), Const 1)))
          = Tint);

  assert (typeof (Let ("id", id_fun,
                       Pair (App (Var "id", Const 1),
                             App (Var "id", Pair (Const 1, Const 2)))))
          = Tproduct (Tint, Tproduct (Tint, Tint)));

  let ty =
    typeof (Fun ("f", Fun ("x", Let ("y", App (Var "f", Var "x"), Var "y"))))
  in
  assert (match ty with
          | Tarrow (Tarrow (Tvar v1, Tvar v2), Tarrow (Tvar v3, Tvar v4)) ->
              V.equal v1 v3 && V.equal v2 v4
          | _ -> false)

let test_w_negative () =
  assert (cant_type (App (Const 1, Const 2)));

  assert (cant_type (Fun ("x", App (Var "x", Var "x"))));

  assert (cant_type
            (App (Fun ("f", App (Op "+", App (Var "f", Const 1))), id_fun)));

  assert (cant_type
            (Fun ("x", Pair (App (Var "x", Const 1),
                             App (Var "x", Pair (Const 1, Const 2))))));

  assert (cant_type
            (Fun ("x", Let ("z", Var "x",
                            Pair (App (Var "z", Const 1),
                                  App (Var "z", Pair (Const 1, Const 2)))))));

  assert (cant_type
            (Let ("distr_pair",
                  Fun ("f", Pair (App (Var "f", Const 1),
                                  App (Var "f", Pair (Const 1, Const 2)))),
                  App (Var "distr_pair", id_fun))))

let show_examples () =
  let examples =
    [ "1", Const 1;
      "fun x -> x", id_fun;
      "fun x -> x + 1", Fun ("x", plus (Var "x") (Const 1));
      "let id = fun x -> x in (id 1, id (1, 2))",
        Let ("id", id_fun,
             Pair (App (Var "id", Const 1),
                   App (Var "id", Pair (Const 1, Const 2))));
      "fun f -> fun x -> let y = f x in y",
        Fun ("f", Fun ("x", Let ("y", App (Var "f", Var "x"), Var "y")));
    ]
  in
  print_newline ();
  List.iter
    (fun (src, e) -> Format.printf "%-42s : @[<h>%a@]@." src pp_typ (typeof e))
    examples

let () =
  section "1   normalization (head, canon)" test_normalization;
  section "2   unification (occur, unify)" test_unification;
  section "2   unification failures" test_unification_failures;
  section "3   free variables (fvars)" test_fvars;
  section "4   typing environment (add, add_gen, find)" test_env;
  section "5   algorithm W, well-typed programs" test_w_positive;
  section "5   algorithm W, ill-typed programs" test_w_negative;
  show_examples ();
  print_endline "\nAll tests passed."
