open Base

type entry = { title : string; contents : string }

let separator = "=========="

(* Some exports repeat the UTF-8 BOM at the start of later titles. *)
let strip_leading_bom line =
  let prefix = "\u{feff}" in
  if String.is_prefix line ~prefix then
    String.drop_prefix line (String.length prefix)
  else line

let split_blocks lines =
  let finish_block current acc =
    if List.is_empty current then acc else List.rev current :: acc
  in
  let rec loop remaining current acc =
    match remaining with
    | [] -> List.rev (finish_block current acc)
    | line :: tail ->
        if String.( = ) (String.strip line) separator then
          loop tail [] (finish_block current acc)
        else loop tail (line :: current) acc
  in
  loop lines [] []

let parse_entry block =
  match block with
  | title :: metadata :: body ->
      let title = String.strip title |> strip_leading_bom |> String.strip in
      if
        String.is_empty title
        || not (String.is_substring metadata ~substring:"Your Highlight")
      then None
      else
        let contents =
          body
          |> List.drop_while ~f:(fun line ->
              String.is_empty (String.strip line))
          |> String.concat ~sep:"\n" |> String.strip
        in
        if String.is_empty contents then None else Some { title; contents }
  | _ -> None

let parse_lines input_lines =
  input_lines |> split_blocks |> List.filter_map ~f:parse_entry
