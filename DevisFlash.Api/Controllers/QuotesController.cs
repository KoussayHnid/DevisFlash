using System.Security.Claims;
using System.Security.Cryptography;
using DevisFlash.Api.Data;
using DevisFlash.Api.DTOs;
using DevisFlash.Api.Models;
using DevisFlash.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevisFlash.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/quotes")]
public sealed class QuotesController(AppDbContext db, QuotePdfService pdfService) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IEnumerable<QuoteDto>>> GetAll(CancellationToken cancellationToken)
    {
        var quotes = await db.Quotes.AsNoTracking()
            .Where(quote => quote.UserId == CurrentUserId)
            .Include(quote => quote.Client)
            .Include(quote => quote.Lines)
            .OrderByDescending(quote => quote.CreatedAt)
            .ToListAsync(cancellationToken);
        return Ok(quotes.Select(quote => ToDto(quote, includeSignature: false)));
    }

    [HttpGet("{id:int}")]
    public async Task<ActionResult<QuoteDto>> GetById(int id, CancellationToken cancellationToken)
    {
        var quote = await db.Quotes.AsNoTracking()
            .Where(item => item.UserId == CurrentUserId)
            .Include(item => item.Client)
            .Include(item => item.Lines)
            .FirstOrDefaultAsync(item => item.Id == id, cancellationToken);
        return quote is null ? NotFound() : Ok(ToDto(quote, includeSignature: true));
    }

    [HttpGet("{id:int}/pdf")]
    public async Task<IActionResult> DownloadPdf(int id, CancellationToken cancellationToken)
    {
        var quote = await db.Quotes.AsNoTracking()
            .Where(item => item.UserId == CurrentUserId)
            .Include(item => item.Client)
            .Include(item => item.Lines)
            .Include(item => item.User)
            .FirstOrDefaultAsync(item => item.Id == id, cancellationToken);
        if (quote is null)
            return NotFound();

        var pdf = pdfService.Generate(quote, quote.User!);
        return File(pdf, "application/pdf", $"{quote.Reference}.pdf");
    }

    [HttpGet("summary")]
    public async Task<ActionResult<QuoteSummaryDto>> GetSummary(CancellationToken cancellationToken)
    {
        var quotes = await db.Quotes.AsNoTracking()
            .Where(quote => quote.UserId == CurrentUserId)
            .Select(quote => new { quote.Status, quote.TotalTTC })
            .ToListAsync(cancellationToken);
        var pending = quotes.Where(quote => quote.Status is QuoteStatus.Draft or QuoteStatus.Sent).ToList();
        var signed = quotes.Where(quote => quote.Status == QuoteStatus.Signed).ToList();
        var paid = quotes.Where(quote => quote.Status == QuoteStatus.Paid).ToList();

        return Ok(new QuoteSummaryDto
        {
            PendingTotal = pending.Sum(quote => quote.TotalTTC),
            SignedTotal = signed.Sum(quote => quote.TotalTTC),
            PaidTotal = paid.Sum(quote => quote.TotalTTC),
            PendingCount = pending.Count,
            DraftCount = quotes.Count(quote => quote.Status == QuoteStatus.Draft),
            SentCount = quotes.Count(quote => quote.Status == QuoteStatus.Sent),
            SignedCount = signed.Count,
            PaidCount = paid.Count,
            ExpiredCount = quotes.Count(quote => quote.Status == QuoteStatus.Expired)
        });
    }

    [HttpPost]
    public async Task<ActionResult<QuoteDto>> Create(CreateQuoteRequest request, CancellationToken cancellationToken)
    {
        var client = await db.Clients.FirstOrDefaultAsync(
            item => item.Id == request.ClientId && item.UserId == CurrentUserId,
            cancellationToken);
        if (client is null)
            return BadRequest(new { message = "Le client indiqué est introuvable." });

        var quote = new Quote
        {
            Reference = await GenerateReferenceAsync(cancellationToken),
            PublicToken = CreatePublicToken(),
            UserId = CurrentUserId,
            ClientId = client.Id,
            Client = client,
            CreatedAt = DateTime.UtcNow,
            Status = QuoteStatus.Sent,
            Lines = request.Lines.Select(line => new QuoteLine
            {
                Description = line.Description.Trim(),
                Unit = string.IsNullOrWhiteSpace(line.Unit) ? "unité" : line.Unit.Trim(),
                Quantity = line.Quantity,
                UnitPriceHT = line.UnitPriceHT,
                VatRate = line.VatRate
            }).ToList()
        };

        quote.TotalHT = quote.Lines.Sum(line => RoundMoney(line.Quantity * line.UnitPriceHT));
        quote.TotalVAT = quote.Lines.Sum(line =>
        {
            var lineTotalHT = RoundMoney(line.Quantity * line.UnitPriceHT);
            return RoundMoney(lineTotalHT * line.VatRate / 100m);
        });
        quote.TotalTTC = quote.TotalHT + quote.TotalVAT;

        db.Quotes.Add(quote);
        await db.SaveChangesAsync(cancellationToken);

        return CreatedAtAction(nameof(GetById), new { id = quote.Id }, ToDto(quote, includeSignature: false));
    }

    private async Task<string> GenerateReferenceAsync(CancellationToken cancellationToken)
    {
        var prefix = $"DEV-{DateTime.UtcNow:yyyy}-";
        var existing = await db.Quotes.AsNoTracking()
            .Where(quote => quote.Reference.StartsWith(prefix))
            .Select(quote => quote.Reference)
            .ToListAsync(cancellationToken);
        var sequence = existing
            .Select(reference => int.TryParse(reference[prefix.Length..], out var value) ? value : 0)
            .DefaultIfEmpty()
            .Max();
        string reference;
        do
        {
            reference = $"{prefix}{++sequence:000}";
        } while (await db.Quotes.AnyAsync(quote => quote.Reference == reference, cancellationToken));

        return reference;
    }

    private static string CreatePublicToken() =>
        Convert.ToBase64String(RandomNumberGenerator.GetBytes(32))
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');

    private static decimal RoundMoney(decimal amount) =>
        decimal.Round(amount, 2, MidpointRounding.AwayFromZero);

    private static QuoteDto ToDto(Quote quote, bool includeSignature) => new()
    {
        Id = quote.Id,
        Reference = quote.Reference,
        PublicToken = quote.PublicToken,
        ClientId = quote.ClientId,
        ClientName = quote.Client?.FullName ?? string.Empty,
        Status = quote.Status.ToString(),
        CreatedAt = quote.CreatedAt,
        SignedAt = quote.SignedAt,
        SignatureBase64 = includeSignature ? quote.SignatureBase64 : null,
        TotalHT = quote.TotalHT,
        TotalVAT = quote.TotalVAT,
        TotalTTC = quote.TotalTTC,
        Lines = quote.Lines.Select(line => new QuoteLineDto
        {
            Id = line.Id,
            Description = line.Description,
            Unit = line.Unit,
            Quantity = line.Quantity,
            UnitPriceHT = line.UnitPriceHT,
            VatRate = line.VatRate,
            TotalHT = RoundMoney(line.Quantity * line.UnitPriceHT),
            TotalTTC = RoundMoney(line.Quantity * line.UnitPriceHT)
                + RoundMoney(RoundMoney(line.Quantity * line.UnitPriceHT) * line.VatRate / 100m)
        }).ToList()
    };

    private int CurrentUserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
}
