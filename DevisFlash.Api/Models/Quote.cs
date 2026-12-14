namespace DevisFlash.Api.Models;

public sealed class Quote
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public User? User { get; set; }
    public string Reference { get; set; } = string.Empty;
    public string PublicToken { get; set; } = string.Empty;
    public int ClientId { get; set; }
    public Client? Client { get; set; }
    public QuoteStatus Status { get; set; } = QuoteStatus.Draft;
    public DateTime CreatedAt { get; set; }
    public DateTime? SignedAt { get; set; }
    public string? SignatureBase64 { get; set; }
    public decimal TotalHT { get; set; }
    public decimal TotalVAT { get; set; }
    public decimal TotalTTC { get; set; }
    public List<QuoteLine> Lines { get; set; } = [];
}
