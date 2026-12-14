using System.ComponentModel.DataAnnotations;

namespace DevisFlash.Api.DTOs;

public sealed class RegisterRequest
{
    [Required, MinLength(2), MaxLength(200)]
    public string FullName { get; set; } = string.Empty;

    [Required, MinLength(2), MaxLength(200)]
    public string CompanyName { get; set; } = string.Empty;

    [Required, EmailAddress, MaxLength(254)]
    public string Email { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string Phone { get; set; } = string.Empty;

    [Required, MinLength(8), MaxLength(128)]
    public string Password { get; set; } = string.Empty;
}

public sealed class LoginRequest
{
    [Required, EmailAddress, MaxLength(254)]
    public string Email { get; set; } = string.Empty;

    [Required, MaxLength(128)]
    public string Password { get; set; } = string.Empty;
}

public sealed class AuthResponse
{
    public string Token { get; set; } = string.Empty;
    public UserDto User { get; set; } = new();
}

public sealed class UserDto
{
    public int Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string CompanyName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string? Address { get; set; }
    public string? TaxId { get; set; }
    public string Currency { get; set; } = "€";
    public string? PaymentTerms { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class UpdateProfileRequest
{
    [Required, MinLength(2), MaxLength(200)]
    public string FullName { get; set; } = string.Empty;

    [Required, MinLength(2), MaxLength(200)]
    public string CompanyName { get; set; } = string.Empty;

    [Required, EmailAddress, MaxLength(254)]
    public string Email { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string Phone { get; set; } = string.Empty;

    [Required, MaxLength(500)]
    public string Address { get; set; } = string.Empty;

    [Required, MaxLength(100)]
    public string TaxId { get; set; } = string.Empty;

    [Required, MaxLength(10)]
    public string Currency { get; set; } = "€";

    [Required, MaxLength(1000)]
    public string PaymentTerms { get; set; } =
        "Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.";
}
