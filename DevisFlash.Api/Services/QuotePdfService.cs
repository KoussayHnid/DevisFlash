using System.Globalization;
using DevisFlash.Api.Models;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;

namespace DevisFlash.Api.Services;

public sealed class QuotePdfService
{
    private static readonly Color Ink = Color.FromHex("#0F172A");
    private static readonly Color Blue = Color.FromHex("#2563EB");
    private static readonly Color Muted = Color.FromHex("#64748B");
    private static readonly Color Line = Color.FromHex("#E2E8F0");
    private static readonly Color Soft = Color.FromHex("#F8FAFC");
    private const string DefaultPaymentTerms =
        "Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.";
    private static readonly CultureInfo FrenchCulture = CultureInfo.GetCultureInfo("fr-FR");

    public byte[] Generate(Quote quote, User user)
    {
        var signature = DecodeSignature(quote.SignatureBase64);
        var document = Document.Create(document =>
        {
            document.Page(page =>
            {
                page.Size(PageSizes.A4);
                page.Margin(38);
                page.DefaultTextStyle(style => style.FontSize(9).FontColor(Ink));
                page.Header().Element(container => ComposeHeader(container, quote, user));
                page.Content().PaddingTop(20).Column(column =>
                {
                    column.Spacing(16);
                    column.Item().Element(container => ComposeClient(container, quote.Client));
                    column.Item().Element(container => ComposeLines(container, quote, user.Currency));
                    column.Item().AlignRight().Element(container => ComposeTotals(container, quote, user.Currency));
                    column.Item().Element(container => ComposeTermsAndSignature(
                        container, user.PaymentTerms ?? DefaultPaymentTerms, signature, quote.SignedAt));
                });
                page.Footer().PaddingTop(10).BorderTop(1).BorderColor(Line).Row(row =>
                {
                    row.RelativeItem().Text(user.CompanyName).FontSize(8).FontColor(Muted);
                    row.ConstantItem(90).AlignRight().Text(text =>
                    {
                        text.Span("Page ").FontSize(8).FontColor(Muted);
                        text.CurrentPageNumber().FontSize(8).FontColor(Muted);
                        text.Span(" / ").FontSize(8).FontColor(Muted);
                        text.TotalPages().FontSize(8).FontColor(Muted);
                    });
                });
            });
        });

        return document.GeneratePdf();
    }

    private static void ComposeHeader(IContainer container, Quote quote, User user)
    {
        container.Column(column =>
        {
            column.Item().Row(row =>
            {
                row.RelativeItem(1.3f).Column(company =>
                {
                    company.Item().Text(user.CompanyName).FontSize(17).Bold().FontColor(Ink);
                    company.Item().PaddingTop(6).Text(user.FullName).FontSize(9).SemiBold();
                    AddDetail(company, user.Address);
                    AddDetail(company, user.Phone);
                    AddDetail(company, user.Email);
                    AddDetail(company, user.TaxId);
                });
                row.RelativeItem().AlignRight().Column(quoteInfo =>
                {
                    quoteInfo.Item().AlignRight().Text("DEVIS").FontSize(25).Bold().FontColor(Blue);
                    quoteInfo.Item().PaddingTop(5).AlignRight()
                        .Text(quote.Reference).FontSize(11).SemiBold().FontColor(Ink);
                    quoteInfo.Item().PaddingTop(5).AlignRight()
                        .Text($"Créé le {FormatDate(quote.CreatedAt)}").FontColor(Muted);
                    quoteInfo.Item().AlignRight()
                        .Text($"Valable jusqu’au {FormatDate(quote.CreatedAt.AddDays(30))}")
                        .FontColor(Muted);
                });
            });
            column.Item().PaddingTop(12).BorderBottom(2).BorderColor(Blue);
        });
    }

    private static void AddDetail(ColumnDescriptor column, string? value)
    {
        if (!string.IsNullOrWhiteSpace(value))
            column.Item().PaddingTop(2).Text(value).FontSize(8).FontColor(Muted);
    }

    private static void ComposeClient(IContainer container, Client? client)
    {
        container.Background(Soft).BorderLeft(3).BorderColor(Blue).Padding(12).Column(column =>
        {
            column.Item().Text("CLIENT").FontSize(8).Bold().FontColor(Blue);
            column.Item().PaddingTop(5).Text(client?.FullName ?? "Client").FontSize(11).SemiBold();
            if (!string.IsNullOrWhiteSpace(client?.Address))
                column.Item().PaddingTop(2).Text(client.Address).FontColor(Muted);
            if (!string.IsNullOrWhiteSpace(client?.Phone))
                column.Item().PaddingTop(2).Text(client.Phone).FontColor(Muted);
            if (!string.IsNullOrWhiteSpace(client?.Email))
                column.Item().PaddingTop(2).Text(client.Email).FontColor(Muted);
        });
    }

    private static void ComposeLines(IContainer container, Quote quote, string currency)
    {
        container.Table(table =>
        {
            table.ColumnsDefinition(columns =>
            {
                columns.RelativeColumn(4);
                columns.RelativeColumn(1);
                columns.RelativeColumn(1);
                columns.RelativeColumn(1.5f);
                columns.RelativeColumn(1);
                columns.RelativeColumn(1.5f);
            });

            table.Header(header =>
            {
                HeaderCell(header.Cell(), "Désignation");
                HeaderCell(header.Cell(), "Unité");
                HeaderCell(header.Cell(), "Qté");
                HeaderCell(header.Cell(), "P.U. HT");
                HeaderCell(header.Cell(), "TVA %");
                HeaderCell(header.Cell(), "Total HT", true);
            });

            foreach (var (line, index) in quote.Lines.Select((line, index) => (line, index)))
            {
                var background = index % 2 == 0 ? Colors.White : Soft;
                BodyCell(table.Cell(), line.Description, background);
                BodyCell(table.Cell(), line.Unit, background);
                BodyCell(table.Cell(), FormatNumber(line.Quantity), background);
                BodyCell(table.Cell(), FormatMoney(line.UnitPriceHT, currency), background);
                BodyCell(table.Cell(), $"{FormatNumber(line.VatRate)} %", background);
                BodyCell(table.Cell(), FormatMoney(CalculateLineTotalHT(line), currency), background, true);
            }
        });
    }

    private static void HeaderCell(IContainer container, string value, bool alignRight = false)
    {
        var cell = container.Background(Ink).PaddingVertical(9).PaddingHorizontal(6);
        if (alignRight)
            cell = cell.AlignRight();
        cell.Text(value).FontSize(7).Bold().FontColor(Colors.White);
    }

    private static void BodyCell(
        IContainer container,
        string value,
        Color background,
        bool alignRight = false)
    {
        var cell = container.Background(background).PaddingVertical(8).PaddingHorizontal(6)
            .BorderBottom(1).BorderColor(Line);
        if (alignRight)
            cell = cell.AlignRight();
        cell.Text(value).FontSize(8);
    }

    private static void ComposeTotals(IContainer container, Quote quote, string currency)
    {
        container.Width(225).Column(column =>
        {
            TotalRow(column, "Total HT", quote.TotalHT, currency, false);
            TotalRow(column, "Total TVA", quote.TotalVAT, currency, false);
            column.Item().PaddingTop(5).Background(Ink).Padding(10).Row(row =>
            {
                row.RelativeItem().Text("TOTAL TTC").Bold().FontColor(Colors.White);
                row.AutoItem().AlignRight().Text(FormatMoney(quote.TotalTTC, currency))
                    .Bold().FontColor(Colors.White);
            });
        });
    }

    private static void TotalRow(
        ColumnDescriptor column,
        string label,
        decimal amount,
        string currency,
        bool emphasize)
    {
        column.Item().PaddingVertical(4).Row(row =>
        {
            var labelText = row.RelativeItem().Text(label);
            var amountText = row.AutoItem().AlignRight().Text(FormatMoney(amount, currency));
            if (emphasize)
            {
                labelText.Bold();
                amountText.Bold();
            }
            else
            {
                labelText.FontColor(Muted);
                amountText.FontColor(Muted);
            }
        });
    }

    private static void ComposeTermsAndSignature(
        IContainer container,
        string paymentTerms,
        byte[]? signature,
        DateTime? signedAt)
    {
        container.Column(column =>
        {
            column.Item().Text("CONDITIONS DE RÈGLEMENT").FontSize(8).Bold().FontColor(Blue);
            column.Item().PaddingTop(4).Text(paymentTerms).FontSize(8).FontColor(Muted);
            column.Item().PaddingTop(10).Border(1).BorderColor(Line).Padding(10).MinHeight(78)
                .Row(row =>
                {
                    row.RelativeItem().Column(agreement =>
                    {
                        agreement.Item().Text("Bon pour accord").Bold();
                        agreement.Item().PaddingTop(6).Text("Date et signature du client")
                            .FontSize(8).FontColor(Muted);
                        if (signedAt.HasValue)
                            agreement.Item().PaddingTop(3).Text($"Signé le {FormatDate(signedAt.Value)}")
                                .FontSize(8).FontColor(Blue);
                    });

                    if (signature is not null)
                        row.ConstantItem(135).Height(58).Image(signature).FitArea();
                    else
                        row.ConstantItem(135).AlignBottom().PaddingBottom(4)
                            .BorderBottom(1).BorderColor(Muted);
                });
        });
    }

    private static byte[]? DecodeSignature(string? signatureBase64)
    {
        if (string.IsNullOrWhiteSpace(signatureBase64))
            return null;

        var separator = signatureBase64.IndexOf(',');
        var encoded = separator >= 0
            ? signatureBase64[(separator + 1)..]
            : signatureBase64;
        return Convert.FromBase64String(encoded);
    }

    private static decimal CalculateLineTotalHT(QuoteLine line) =>
        decimal.Round(line.Quantity * line.UnitPriceHT, 2, MidpointRounding.AwayFromZero);

    private static string FormatDate(DateTime value) => value.ToString("dd/MM/yyyy", FrenchCulture);

    private static string FormatNumber(decimal value) => value.ToString("0.##", FrenchCulture);

    private static string FormatMoney(decimal amount, string currency) =>
        $"{amount.ToString("N2", FrenchCulture)} {currency}";
}
