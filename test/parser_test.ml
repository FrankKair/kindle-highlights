open Base
open Kindle

let check_option expected actual =
  Alcotest.(check (option (pair string string))) "parsed block" expected actual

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
  List.iter cases ~f:(fun block -> check_option None (Parser.parse_block block))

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
  check_option
    (Some ("Book title", "First line  \n\nSecond line"))
    (Parser.parse_block block)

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
  let entries = Parser.parse_lines lines in
  match entries with
  | [ { title = "Book"; _ }; entry ] ->
      check_option
        (Some ("Book", "Quote with \u{feff} marker"))
        (Some (entry.Parser.title, entry.Parser.contents))
  | _ -> Alcotest.fail "expected two normalized titles"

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
