# دفتر العملاء (customer-cards)

Arabic RTL Android app for managing customer records and tracking card and
goods delivery. Fully offline: no internet permission, no backup, no update
check. Data lives in a local SQLite database on the device.

- Each customer: name, family size, card PIN (hidden by default, with
  show/hide and copy).
- Right circle on each row: card received (turns green). Left circle: goods
  delivered (turns blue).
- Add, edit (long-press a row), delete with confirmation, search by name,
  filters for card/goods state, counters at the top.

Built with Flutter. Releases are signed with the key backed up in the private
`customer-cards-keystore` repo.
