using System.ComponentModel.DataAnnotations;

namespace DevisFlash.Api.DTOs;

public sealed class ServiceItemDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public decimal UnitPriceHT { get; set; }
    public decimal DefaultVatRate { get; set; }
    public string Unit { get; set; } = string.Empty;
}

public sealed class ServiceItemRequest
{
    [Required, MinLength(1), MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    [MaxLength(1000)]
    public string Description { get; set; } = string.Empty;

    [Range(typeof(decimal), "0", "100000000", ParseLimitsInInvariantCulture = true)]
    public decimal UnitPriceHT { get; set; }

    [Range(typeof(decimal), "0", "100", ParseLimitsInInvariantCulture = true)]
    public decimal DefaultVatRate { get; set; }

    [Required, MinLength(1), MaxLength(50)]
    public string Unit { get; set; } = string.Empty;
}
