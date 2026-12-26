using ReceiptCalc
using Test

@testset "ReceiptCalc" begin
    items = [LineItem("Coffee", 2, 4.50), LineItem("Bagel", 1, 3.00)]
    r = receipt_calc(items; discount_percent=10, tax_rate_percent=8.25,
                     amount_paid=20)
    @test r.line_totals_cents == [900, 300]
    @test r.subtotal_cents == 1200
    @test r.discount_cents == 120
    @test r.taxable_cents == 1080
    @test r.tax_cents == 89
    @test r.total_cents == 1169
    @test r.change_cents == 831
    @test r.balance_due_cents == 0

    # Tax is applied after discount, not before.
    r2 = receipt_calc([LineItem("X", 1, 100.00)];
                      discount_percent=10, tax_rate_percent=10)
    @test r2.tax_cents == 900
    @test r2.total_cents == 9900

    # Half-up rounding at each step (2.675 -> 268 cents, not 267).
    r3 = receipt_calc([LineItem("Y", 1, 2.675)])
    @test r3.total_cents == 268

    # Partial payment: balance due, no change.
    r4 = receipt_calc(items; amount_paid=5)
    @test r4.balance_due_cents == 700
    @test r4.change_cents == 0

    @test verify_receipt(items; claimed_total=12.00)
    @test !verify_receipt(items; claimed_total=12.01)

    @test_throws ArgumentError receipt_calc(LineItem[])
    @test_throws ArgumentError LineItem("Z", 0, 1.00)
    @test_throws ArgumentError receipt_calc(items; discount_percent=101)

    text = format_receipt(items, r)
    @test occursin("TOTAL  11.69", text)
    @test occursin("Change  8.31", text)
end
