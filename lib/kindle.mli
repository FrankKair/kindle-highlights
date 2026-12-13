module Parser = Parser
module Store = Store

module Bookshelf : sig
  type t

  val of_entries : Parser.entry list -> t
  (** Group by title and keep the first occurrence of each quote in input order.
  *)

  val highlight_count : t -> int
  val books : t -> string list
  val quotes : t -> string -> string list option
end
