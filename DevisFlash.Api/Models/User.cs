namespace DevisFlash.Api.Models;

public sealed class User
{
    public int Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string CompanyName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string? Address { get; set; }
    public string? TaxId { get; set; }
    public string Currency { get; set; } = "€";
    public string? PaymentTerms { get; set; } =
        "Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.";
    public string PasswordHash { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
    public List<Client> Clients { get; set; } = [];
    public List<ServiceItem> ServiceItems { get; set; } = [];
    public List<Quote> Quotes { get; set; } = [];
}
