# ReceiptCalc.jl

Receipt arithmetic the way point-of-sale systems and printed receipts do
it, in pure Julia with zero dependencies:

- line items (`qty × unit_price`), discount, sales tax, total, change,
  and balance due on a partial payment
- every amount rounded **half-up to whole cents at each step**
- **tax applied after discount** (the order most receipt generators get
  wrong — see [receipt math errors](https://buildreceipt.com/receipt-math-errors))
- all money handled as integer cents internally, so no cent is lost to
  binary floating point

## Usage

```julia
using ReceiptCalc

items = [LineItem("Coffee", 2, 4.50), LineItem("Bagel", 1, 3.00)]
r = receipt_calc(items; discount_percent=10, tax_rate_percent=8.25,
                 amount_paid=20)
r.total_cents   # 1169  ($11.69)
r.change_cents  # 831   ($8.31)
r.balance_due_cents  # 0

print(format_receipt(items, r))
verify_receipt(items; claimed_total=12.00)  # true
```

The same calculation is available as a free JSON API (no key, nothing
stored): <https://buildreceipt.com/api-docs>.

Disclosure: this package is made by Jimmy, the same team behind
[BuildReceipt](https://buildreceipt.com). If you would rather make a
printable receipt in the browser — free, no sign-up, no watermark,
processed locally — use the
[blank receipt template](https://buildreceipt.com/blank-receipt-template).
For an honest comparison of receipt generators, see
[best receipt generator](https://buildreceipt.com/best-receipt-generator).

## License

MIT
