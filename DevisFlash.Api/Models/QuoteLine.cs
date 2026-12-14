namespace DevisFlash.Api.Models;

public sealed class QuoteLine
{
    public int Id { get; set; }
    public int QuoteId { get; set; }
    public Quote? Quote { get; set; }
    public string Description { get; set; } = string.Empty;
    public string Unit { get; set; } = "unité";
    public decimal Quantity { get; set; }
    public decimal UnitPriceHT { get; set; }
    public decimal VatRate { get; set; }
}
