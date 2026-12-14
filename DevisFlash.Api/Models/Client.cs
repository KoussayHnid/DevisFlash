namespace DevisFlash.Api.Models;

public sealed class Client
{
    public int Id { get; set; }
    public int UserId { get; set; }
    public User? User { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Address { get; set; } = string.Empty;
    public List<Quote> Quotes { get; set; } = [];
}
