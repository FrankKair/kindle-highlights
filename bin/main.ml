open Core
open Kindle

let library_path () =
  match Store.default_path () with
  | Ok path -> path
  | Error error ->
      eprintf "Could not locate the saved library: %s\n"
        (Store.error_to_string error);
      exit 1

let browse_books bookshelf =
  match Browser.browse_books bookshelf with
  | Ok () -> ()
  | Error message ->
      eprintf "%s\n" message;
      exit 1

let browse () =
  let path = library_path () in
  match Store.load ~path with
  | Ok entries -> browse_books (Bookshelf.of_entries entries)
  | Error Store.Missing_file ->
      eprintf
        "No saved highlights found. Run kindle_highlights load FILE first.\n";
      exit 1
  | Error error ->
      eprintf "Could not load saved highlights (%s): %s\n" path
        (Store.error_to_string error);
      exit 1

let print_summary filepath (report : Parser.report) bookshelf =
  let count n noun = sprintf "%d %s%s" n noun (if n = 1 then "" else "s") in
  let total = List.length report.entries in
  let unique = Bookshelf.highlight_count bookshelf in
  printf "Loaded %s from %s.\n" (count total "highlight") filepath;
  printf "%s across %s (%s).\n"
    (count unique "unique highlight")
    (count (List.length (Bookshelf.books bookshelf)) "book")
    (count (total - unique) "duplicate");
  let skipped =
    [
      (report.notes, "note");
      (report.bookmarks, "bookmark");
      (report.empty_highlights, "empty highlight");
      (report.other, "other block");
    ]
    |> List.filter_map ~f:(fun (n, noun) ->
        if n = 0 then None else Some (count n noun))
  in
  if not (List.is_empty skipped) then
    printf "Skipped %s.\n" (String.concat ~sep:", " skipped);
  Out_channel.flush stdout

let load_and_browse filepath =
  let lines =
    try In_channel.read_lines filepath
    with Sys_error message ->
      eprintf "Could not read clippings file (%s): %s\n" filepath message;
      exit 1
  in
  let report = Parser.parse_lines lines in
  let path = library_path () in
  match Store.save ~path report.entries with
  | Error error ->
      eprintf "Could not save highlights (%s): %s\n" path
        (Store.error_to_string error);
      exit 1
  | Ok () ->
      let bookshelf = Bookshelf.of_entries report.entries in
      print_summary filepath report bookshelf;
      browse_books bookshelf

let load_command =
  Command.basic ~summary:"Replace saved highlights from a clippings file"
    Command.Let_syntax.(
      let%map_open filepath = anon ("FILE" %: string) in
      fun () -> load_and_browse filepath)

let command =
  Command.group ~summary:"Browse saved Kindle highlights"
    ~body:(fun ~path:_ -> browse ())
    [ ("load", load_command) ]

let () = Command_unix.run ~version:"0.0.1" ~build_info:"First version" command
