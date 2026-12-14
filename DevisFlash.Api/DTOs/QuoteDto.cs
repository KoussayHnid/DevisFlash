using System.ComponentModel.DataAnnotations;

namespace DevisFlash.Api.DTOs;

public sealed class QuoteDto
{
    public int Id { get; set; }
    public string Reference { get; set; } = string.Empty;
    public string PublicToken { get; set; } = string.Empty;
    public int ClientId { get; set; }
    public string ClientName { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
    public DateTime? SignedAt { get; set; }
    public string? SignatureBase64 { get; set; }
    public decimal TotalHT { get; set; }
    public decimal TotalVAT { get; set; }
    public decimal TotalTTC { get; set; }
    public List<QuoteLineDto> Lines { get; set; } = [];
}

public sealed class QuoteLineDto
{
    public int Id { get; set; }
    public string Description { get; set; } = string.Empty;
    public string Unit { get; set; } = "unité";
    public decimal Quantity { get; set; }
    public decimal UnitPriceHT { get; set; }
    public decimal VatRate { get; set; }
    public decimal TotalHT { get; set; }
    public decimal TotalTTC { get; set; }
}

public sealed class CreateQuoteRequest
{
    [Range(1, int.MaxValue)]
    public int ClientId { get; set; }

    [Required, MinLength(1)]
    public List<CreateQuoteLineRequest> Lines { get; set; } = [];
}

public sealed class CreateQuoteLineRequest
{
    [Required, MinLength(1), MaxLength(500)]
    public string Description { get; set; } = string.Empty;

    [MaxLength(50)]
    public string Unit { get; set; } = "unité";

    [Range(typeof(decimal), "0.01", "1000000", ParseLimitsInInvariantCulture = true)]
    public decimal Quantity { get; set; }

    [Range(typeof(decimal), "0", "100000000", ParseLimitsInInvariantCulture = true)]
    public decimal UnitPriceHT { get; set; }

    [Range(typeof(decimal), "0", "100", ParseLimitsInInvariantCulture = true)]
    public decimal VatRate { get; set; }
}

public sealed class QuoteSummaryDto
{
    public decimal PendingTotal { get; set; }
    public decimal SignedTotal { get; set; }
    public decimal PaidTotal { get; set; }
    public int PendingCount { get; set; }
    public int DraftCount { get; set; }
    public int SentCount { get; set; }
    public int SignedCount { get; set; }
    public int PaidCount { get; set; }
    public int ExpiredCount { get; set; }
}
