open Base
open Kindle

let text =
  QCheck.Gen.(
    map
      (fun s -> "x" ^ s ^ "y")
      (string_size ~gen:(char_range ' ' '~') (0 -- 60)))

let mixed_file =
  let open QCheck.Gen in
  let highlight =
    map
      (fun (title, lines) ->
        ( Some (title, String.concat ~sep:"\n" lines),
          [ "\u{feff} " ^ title ^ " "; "- Your Highlight on page 1"; "" ]
          @ lines @ [ "  " ] ))
      (pair text (list_size (1 -- 4) text))
  in
  let skipped =
    oneof_list
      [
        [];
        [ "Title" ];
        [ "Title"; "- Your Bookmark"; "" ];
        [ "Title"; "- Your Note"; ""; "Note" ];
        [ "Title"; "- Your Highlight"; "  " ];
      ]
    |> map (fun lines -> (None, lines))
  in
  pair highlight (list_size (0 -- 12) (oneof [ highlight; skipped ]))

let mixed_blocks =
  QCheck.Test.make ~name:"mixed blocks yield exactly the highlights in order"
    (QCheck.make mixed_file) (fun (first, rest) ->
      let blocks = first :: rest in
      let lines =
        List.concat_map blocks ~f:(fun (_, lines) -> "  ========== " :: lines)
      in
      let expected = List.filter_map blocks ~f:fst in
      let actual =
        (Parser.parse_lines lines).entries
        |> List.map ~f:(fun (e : Parser.entry) -> (e.title, e.contents))
      in
      List.equal
        (fun (a, b) (c, d) -> String.equal a c && String.equal b d)
        expected actual)

let arbitrary_input =
  QCheck.Test.make ~name:"arbitrary input never raises"
    (QCheck.list QCheck.string) (fun lines ->
      ignore (Parser.parse_lines lines : Parser.report);
      true)

let dedup =
  QCheck.Test.make ~name:"deduplication preserves first occurrence"
    (QCheck.make
       QCheck.Gen.(list_size (1 -- 30) (oneof_list [ "A"; "B"; "C"; "D" ])))
    (fun quotes ->
      let entries =
        List.map quotes ~f:(fun contents -> { Parser.title = "Book"; contents })
      in
      let expected =
        List.filteri quotes ~f:(fun i q ->
            not (List.mem (List.take quotes i) q ~equal:String.equal))
      in
      Option.equal (List.equal String.equal) (Some expected)
        (Bookshelf.quotes (Bookshelf.of_entries entries) "Book"))

let () =
  Alcotest.run "properties"
    [
      ( "parser",
        List.map
          [ mixed_blocks; arbitrary_input ]
          ~f:QCheck_alcotest.to_alcotest );
      ("bookshelf", [ QCheck_alcotest.to_alcotest dedup ]);
    ]
