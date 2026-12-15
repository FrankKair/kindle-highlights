open Base
module Parser = Parser
module Store = Store

module Bookshelf = struct
  type t = string list Map.M(String).t

  let of_entries entries =
    entries
    |> List.map ~f:(fun (entry : Parser.entry) -> (entry.title, entry.contents))
    |> Map.of_alist_multi (module String)
    |> Map.map ~f:(List.stable_dedup ~compare:String.compare)

  let highlight_count t = Map.sum (module Int) t ~f:List.length
  let books t = Map.keys t
  let quotes t book = Map.find t book
end
