namespace DevisFlash.Api.Models;

public sealed class ServiceItem
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public User? User { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public decimal UnitPriceHT { get; set; }
    public decimal DefaultVatRate { get; set; }
    public string Unit { get; set; } = string.Empty;
}
