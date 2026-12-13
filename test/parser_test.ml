open Base
open Kindle

let check_entries expected lines =
  let actual =
    (Parser.parse_lines lines).entries
    |> List.map ~f:(fun (e : Parser.entry) -> (e.title, e.contents))
  in
  Alcotest.(check (list (pair string string))) "parsed entries" expected actual

let test_rejects_malformed_blocks () =
  let cases =
    [
      [];
      [ "Only a title" ];
      [ ""; "- Your Highlight on page 1"; ""; "Quote" ];
      [ "Book"; "- Your Note on page 1"; ""; "Quote" ];
      [ "Book"; "- Your Highlight on page 1"; ""; "" ];
    ]
  in
  List.iter cases ~f:(check_entries [])

let test_normalizes_title_and_content () =
  let block =
    [
      "  Book title  ";
      "- Your Highlight on page 1";
      "";
      "  First line  ";
      "";
      "Second line";
      "  ";
    ]
  in
  check_entries [ ("Book title", "First line  \n\nSecond line") ] block

let test_bom_is_removed_from_titles () =
  let lines =
    [
      "\u{feff}Book";
      "- Your Highlight on page 1";
      "First";
      "==========";
      "\u{feff} Book";
      "- Your Highlight on page 2";
      "";
      "Quote with \u{feff} marker";
    ]
  in
  check_entries
    [ ("Book", "First"); ("Book", "Quote with \u{feff} marker") ]
    lines

let () =
  Alcotest.run "parser"
    [
      ( "blocks",
        [
          Alcotest.test_case "rejects malformed blocks" `Quick
            test_rejects_malformed_blocks;
          Alcotest.test_case "preserves internal whitespace" `Quick
            test_normalizes_title_and_content;
          Alcotest.test_case "BOM handling" `Quick
            test_bom_is_removed_from_titles;
        ] );
    ]
