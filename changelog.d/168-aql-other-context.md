* EVENT_CONTEXT.other_context is now a path attribute. AQL paths go
  into it (c/context/other_context[at0001]/items[at0002]/value/value in
  SELECT, WHERE and ORDER BY), where they raised ExecutionError, and
  CONTAINS finds the CLUSTERs and ELEMENTs inside it (from the
  COMPOSITION and from EVENT_CONTEXT), as EHRbase does. Behaviour
  change to note when upgrading: EventContext.path_attributes is
  [:other_context] (was []), and a COMPOSITION's items_at_path and
  path_of_item now reach items inside other_context (were [] and nil),
  so ArchetypeValidator gives those items a path too; a query such as
  CONTAINS ELEMENT may return more rows. (#168)

Semver: minor (expected; decided at the inventory). New paths and
containment; existing queries can return more rows where other_context
holds matching nodes.
