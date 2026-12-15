type entry = { title : string; contents : string }

type report = {
  entries : entry list;
  notes : int;
  bookmarks : int;
  empty_highlights : int;
  other : int;
}

val parse_lines : string list -> report
(** Return highlights in input order and counts of skipped blocks. *)
