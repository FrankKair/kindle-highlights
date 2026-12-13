type entry = { title : string; contents : string }

val parse_lines : string list -> entry list
(** Return highlights in input order, skipping malformed and unsupported blocks.
*)
