open Base

type entry = { title : string; contents : string }

type report = {
  entries : entry list;
  notes : int;
  bookmarks : int;
  empty_highlights : int;
  other : int;
}

let separator = "=========="

(* Some exports repeat the UTF-8 BOM at the start of later titles. *)
let strip_leading_bom line =
  let prefix = "\u{feff}" in
  if String.is_prefix line ~prefix then
    String.drop_prefix line (String.length prefix)
  else line

let add_block report = function
  | [] -> report
  | title :: metadata :: body ->
      let title = String.strip title |> strip_leading_bom |> String.strip in
      let contains substring = String.is_substring metadata ~substring in
      if String.is_empty title then { report with other = report.other + 1 }
      else if contains "Your Highlight" then
        let contents = String.concat ~sep:"\n" body |> String.strip in
        if String.is_empty contents then
          { report with empty_highlights = report.empty_highlights + 1 }
        else { report with entries = { title; contents } :: report.entries }
      else if contains "Your Note" then { report with notes = report.notes + 1 }
      else if contains "Your Bookmark" then
        { report with bookmarks = report.bookmarks + 1 }
      else { report with other = report.other + 1 }
  | [ _ ] -> { report with other = report.other + 1 }

let parse_lines lines =
  let rec loop report block = function
    | [] ->
        let report = add_block report (List.rev block) in
        { report with entries = List.rev report.entries }
    | line :: rest ->
        if String.equal (String.strip line) separator then
          loop (add_block report (List.rev block)) [] rest
        else loop report (line :: block) rest
  in
  loop
    { entries = []; notes = 0; bookmarks = 0; empty_highlights = 0; other = 0 }
    [] lines
