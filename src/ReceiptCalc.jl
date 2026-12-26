"""
    ReceiptCalc

Receipt arithmetic the way point-of-sale systems and printed receipts do
it: every amount is rounded half-up to whole cents at each step, discount
is taken before tax, and a partial payment returns both the change due
and the balance still owed (one of them is always zero).

All money is handled internally as integer cents, so no cent is ever lost
to binary floating point.

Disclosure: this package is made by Jimmy, the same team behind
BuildReceipt (https://buildreceipt.com). For a printable receipt in the
browser — free, no sign-up, no watermark, processed locally — see
https://buildreceipt.com/blank-receipt-template
"""
module ReceiptCalc

export LineItem, Receipt, receipt_calc, verify_receipt, format_receipt

"""
    LineItem(name, qty, unit_price)

One receipt line. `qty` may be fractional (weighed goods); `unit_price`
is in major currency units (dollars), e.g. `4.50`.
"""
struct LineItem
    name::String
    qty::Float64
    unit_price::Float64
    function LineItem(name::AbstractString, qty::Real, unit_price::Real)
        qty > 0 || throw(ArgumentError("qty must be > 0"))
        unit_price >= 0 || throw(ArgumentError("unit_price must be >= 0"))
        return new(String(name), Float64(qty), Float64(unit_price))
    end
end

LineItem(qty::Real, unit_price::Real) = LineItem("", qty, unit_price)

"""
    Receipt

Result of [`receipt_calc`](@ref). All amounts are integer cents:
`subtotal_cents`, `discount_cents`, `taxable_cents`, `tax_cents`,
`total_cents`, `change_cents`, `balance_due_cents`, plus
`line_totals_cents` per item.
"""
struct Receipt
    line_totals_cents::Vector{Int}
    subtotal_cents::Int
    discount_cents::Int
    taxable_cents::Int
    tax_cents::Int
    total_cents::Int
    change_cents::Int
    balance_due_cents::Int
    currency::String
end

# Half-up rounding to integer cents. The small epsilon counters binary
# representation error (e.g. 2.675 stored as 2.67499999...).
_cents(x::Real) = floor(Int, x * 100 + 0.5 + 1e-9)
_round_cents(cents::Real) = floor(Int, cents + 0.5 + 1e-9)

"""
    receipt_calc(items; discount_percent=0, tax_rate_percent=0,
                 amount_paid=0, currency="USD") -> Receipt

Calculate a receipt from `items` (a vector of [`LineItem`](@ref), at most
200). Order of operations: line totals, subtotal, discount, tax on the
discounted amount, total, then change / balance due against
`amount_paid` (major units). Each step rounds half-up to cents.

# Example
```julia
r = receipt_calc([LineItem("Coffee", 2, 4.50), LineItem("Bagel", 1, 3.00)];
                 discount_percent=10, tax_rate_percent=8.25, amount_paid=20)
r.total_cents  # 1169
r.change_cents # 831
```
"""
function receipt_calc(items::AbstractVector{LineItem};
                      discount_percent::Real=0, tax_rate_percent::Real=0,
                      amount_paid::Real=0, currency::AbstractString="USD")
    isempty(items) && throw(ArgumentError("items must not be empty"))
    length(items) <= 200 || throw(ArgumentError("at most 200 items"))
    0 <= discount_percent <= 100 ||
        throw(ArgumentError("discount_percent must be between 0 and 100"))
    0 <= tax_rate_percent <= 100 ||
        throw(ArgumentError("tax_rate_percent must be between 0 and 100"))
    amount_paid >= 0 || throw(ArgumentError("amount_paid must be >= 0"))

    line_totals = [_cents(it.qty * it.unit_price) for it in items]
    subtotal = sum(line_totals)
    discount = _round_cents(subtotal * discount_percent / 100)
    taxable = subtotal - discount
    tax = _round_cents(taxable * tax_rate_percent / 100)
    total = taxable + tax
    paid = _cents(amount_paid)
    change = max(paid - total, 0)
    balance = max(total - paid, 0)
    return Receipt(line_totals, subtotal, discount, taxable, tax, total,
                   change, balance, String(currency))
end

"""
    verify_receipt(items; claimed_total, kwargs...) -> Bool

Recompute the receipt and check the claimed total (major units) matches
to the cent. Extra keyword arguments are passed to [`receipt_calc`](@ref).
"""
function verify_receipt(items::AbstractVector{LineItem};
                        claimed_total::Real, kwargs...)
    r = receipt_calc(items; kwargs...)
    return r.total_cents == _cents(claimed_total)
end

_money(cents::Int) = string(div(cents, 100), ".", lpad(mod(cents, 100), 2, '0'))

"""
    format_receipt(items, receipt) -> String

Plain-text receipt, one line per item plus subtotal, discount, tax,
total, change and balance due.
"""
function format_receipt(items::AbstractVector{LineItem}, r::Receipt)
    io = IOBuffer()
    println(io, "Receipt (", r.currency, ")")
    for (it, lt) in zip(items, r.line_totals_cents)
        label = isempty(it.name) ? "Item" : it.name
        println(io, label, "  x", it.qty, " @ ", _money(_cents(it.unit_price)),
                "  ", _money(lt))
    end
    println(io, "Subtotal  ", _money(r.subtotal_cents))
    r.discount_cents > 0 && println(io, "Discount  -", _money(r.discount_cents))
    r.tax_cents > 0 && println(io, "Tax  ", _money(r.tax_cents))
    println(io, "TOTAL  ", _money(r.total_cents))
    r.change_cents > 0 && println(io, "Change  ", _money(r.change_cents))
    r.balance_due_cents > 0 &&
        println(io, "Balance due  ", _money(r.balance_due_cents))
    return String(take!(io))
end

end # module
