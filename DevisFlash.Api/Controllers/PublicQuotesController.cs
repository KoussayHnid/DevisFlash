using System.Globalization;
using System.Text;
using System.Text.Encodings.Web;
using System.ComponentModel.DataAnnotations;
using DevisFlash.Api.Data;
using DevisFlash.Api.Models;
using DevisFlash.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevisFlash.Api.Controllers;

[ApiController]
[AllowAnonymous]
public sealed class PublicQuotesController(AppDbContext db, QuotePdfService pdfService) : ControllerBase
{
    [HttpGet("/q/{token}")]
    [Produces("text/html")]
    public async Task<IActionResult> ViewQuote(string token, CancellationToken cancellationToken)
    {
        var quote = await db.Quotes.AsNoTracking()
            .Include(item => item.Client)
            .Include(item => item.Lines)
            .Include(item => item.User)
            .FirstOrDefaultAsync(item => item.PublicToken == token, cancellationToken);
        if (quote is null)
            return NotFound("Ce devis n'existe pas ou son lien n'est plus valide.");

        Response.Headers["Cache-Control"] = "no-store";
        var encoder = HtmlEncoder.Default;
        var rows = new StringBuilder();
        foreach (var line in quote.Lines)
        {
            var lineHt = decimal.Round(line.Quantity * line.UnitPriceHT, 2, MidpointRounding.AwayFromZero);
            var lineVat = decimal.Round(lineHt * line.VatRate / 100m, 2, MidpointRounding.AwayFromZero);
            rows.Append("<tr><td>")
                .Append(encoder.Encode(line.Description))
                .Append("</td><td>")
                .Append(encoder.Encode(line.Quantity.ToString("0.##", CultureInfo.GetCultureInfo("fr-FR"))))
                .Append("</td><td>")
                .Append(encoder.Encode($"{line.UnitPriceHT.ToString("N2", CultureInfo.GetCultureInfo("fr-FR"))} {quote.User?.Currency ?? "€"}"))
                .Append("</td><td>")
                .Append(encoder.Encode(line.VatRate.ToString("0.##", CultureInfo.GetCultureInfo("fr-FR"))))
                .Append("%</td><td>")
                .Append(encoder.Encode($"{(lineHt + lineVat).ToString("N2", CultureInfo.GetCultureInfo("fr-FR"))} {quote.User?.Currency ?? "€"}"))
                .Append("</td></tr>");
        }

        var signed = quote.Status is QuoteStatus.Signed or QuoteStatus.Paid;
        var signatureSection = signed
            ? "<p class=\"success\">Ce devis a déjà été signé. Merci !</p>"
            : quote.Status == QuoteStatus.Expired
                ? "<p class=\"success\">Ce devis a expiré et ne peut plus être signé.</p>"
                : quote.Status == QuoteStatus.Sent
                    ? "<div id=\"sign-area\"><label for=\"signature\">Votre signature</label><canvas id=\"signature\" aria-label=\"Zone de signature tactile\"></canvas><div class=\"actions\"><button class=\"clear\" id=\"clear\" type=\"button\">Effacer</button><button id=\"sign\" type=\"button\">Valider et signer</button></div><p id=\"message\" role=\"status\"></p></div>"
                    : "<p class=\"success\">Ce devis n'est pas disponible pour la signature.</p>";

        var html = PageTemplate
            .Replace("__REFERENCE__", encoder.Encode(quote.Reference), StringComparison.Ordinal)
            .Replace("__CLIENT__", encoder.Encode(quote.Client?.FullName ?? string.Empty), StringComparison.Ordinal)
            .Replace("__ROWS__", rows.ToString(), StringComparison.Ordinal)
            .Replace("__TOTAL__", encoder.Encode($"{quote.TotalTTC.ToString("N2", CultureInfo.GetCultureInfo("fr-FR"))} {quote.User?.Currency ?? "€"}"), StringComparison.Ordinal)
            .Replace("__SIGNATURE_SECTION__", signatureSection, StringComparison.Ordinal)
            .Replace("__TOKEN__", encoder.Encode(token), StringComparison.Ordinal);
        return Content(html, "text/html; charset=utf-8");
    }

    [HttpGet("/q/{token}/pdf")]
    public async Task<IActionResult> DownloadPdf(string token, CancellationToken cancellationToken)
    {
        var quote = await db.Quotes.AsNoTracking()
            .Include(item => item.Client)
            .Include(item => item.Lines)
            .Include(item => item.User)
            .FirstOrDefaultAsync(item => item.PublicToken == token, cancellationToken);
        if (quote is null)
            return NotFound("Ce devis n'existe pas ou son lien n'est plus valide.");

        var pdf = pdfService.Generate(quote, quote.User!);
        return File(pdf, "application/pdf", $"{quote.Reference}.pdf");
    }

    [HttpPost("/q/{token}/sign")]
    public async Task<IActionResult> Sign(string token, [FromBody] SignQuoteRequest request, CancellationToken cancellationToken)
    {
        const string dataUrlPrefix = "data:image/png;base64,";
        if (!request.SignatureBase64.StartsWith(dataUrlPrefix, StringComparison.Ordinal))
            return BadRequest(new { message = "La signature doit être une image PNG valide." });

        var encoded = request.SignatureBase64[dataUrlPrefix.Length..];
        if (encoded.Length is < 16 or > 3_000_000)
            return BadRequest(new { message = "La taille de la signature est invalide." });

        byte[] image;
        try
        {
            image = Convert.FromBase64String(encoded);
        }
        catch (FormatException)
        {
            return BadRequest(new { message = "La signature doit être une image PNG valide." });
        }

        byte[] pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];
        if (image.Length < 33
            || !image.Take(pngSignature.Length).SequenceEqual(pngSignature)
            || image[12] != (byte)'I'
            || image[13] != (byte)'H'
            || image[14] != (byte)'D'
            || image[15] != (byte)'R')
            return BadRequest(new { message = "La signature doit être une image PNG valide." });
        var imageWidth = ((uint)image[16] << 24) | ((uint)image[17] << 16) | ((uint)image[18] << 8) | image[19];
        var imageHeight = ((uint)image[20] << 24) | ((uint)image[21] << 16) | ((uint)image[22] << 8) | image[23];
        if (imageWidth is 0 or > 4096 || imageHeight is 0 or > 4096)
            return BadRequest(new { message = "Les dimensions de la signature sont invalides." });

        var quote = await db.Quotes.FirstOrDefaultAsync(item => item.PublicToken == token, cancellationToken);
        if (quote is null)
            return NotFound(new { message = "Ce devis n'existe pas ou son lien n'est plus valide." });
        if (quote.Status == QuoteStatus.Signed)
            return Conflict(new { message = "Ce devis a déjà été signé." });
        if (quote.Status != QuoteStatus.Sent)
            return Conflict(new { message = "Ce devis n'est pas disponible pour la signature." });

        quote.SignatureBase64 = request.SignatureBase64;
        quote.SignedAt = DateTime.UtcNow;
        quote.Status = QuoteStatus.Signed;
        await db.SaveChangesAsync(cancellationToken);
        return Ok(new { message = "Le devis a été signé avec succès.", signedAt = quote.SignedAt });
    }

    private const string PageTemplate = """
        <!doctype html>
        <html lang="fr">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <meta name="theme-color" content="#f5f7fb">
          <title>Devis __REFERENCE__ — DevisFlash</title>
          <style>
            :root{font-family:Inter,system-ui,-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;color:#14213d;background:#f5f7fb;font-synthesis:none}
            *{box-sizing:border-box}body{margin:0;padding:24px 16px}.card{max-width:680px;margin:0 auto;background:#fff;border:1px solid #e6eaf0;border-radius:20px;padding:24px;box-shadow:0 12px 40px #14213d0d}
            .brand{font-weight:800;color:#2563eb;letter-spacing:-.04em;font-size:20px}.muted{color:#64748b}h1{font-size:24px;margin:24px 0 6px}.table-wrap{overflow-x:auto}table{width:100%;min-width:520px;border-collapse:collapse;margin:24px 0}th,td{text-align:left;padding:13px 8px;border-bottom:1px solid #e6eaf0}th{font-size:12px;color:#64748b;text-transform:uppercase}td:last-child,th:last-child{text-align:right}.total{display:flex;justify-content:space-between;font-size:18px;font-weight:800;padding:12px 0 24px}label{display:block;font-weight:700;margin-bottom:8px}canvas{width:100%;height:180px;border:1px dashed #94a3b8;border-radius:12px;touch-action:none;background:#fff}.actions{display:flex;gap:12px;margin-top:12px}button{border:0;border-radius:12px;padding:14px 18px;font-size:15px;font-weight:700;cursor:pointer}#sign{flex:1;background:#2563eb;color:#fff}.clear{background:#eef2f7;color:#334155}.success{padding:16px;border-radius:12px;background:#ecfdf5;color:#047857;font-weight:700}#message{min-height:22px;color:#b91c1c}
            .download{display:inline-block;margin:4px 0 8px;padding:12px 16px;border-radius:12px;background:#2563eb;color:#fff;text-decoration:none;font-weight:700}
            @media(max-width:480px){body{padding:12px}.card{padding:18px;border-radius:16px}h1{font-size:21px}}
          </style>
        </head>
        <body><main class="card">
          <div class="brand">DevisFlash</div>
          <h1>Devis __REFERENCE__</h1>
          <p class="muted">Préparé pour __CLIENT__</p>
          <a class="download" href="/q/__TOKEN__/pdf" download>Télécharger le PDF</a>
          <div class="table-wrap"><table><thead><tr><th>Prestation</th><th>Qté</th><th>Prix HT</th><th>TVA</th><th>Total TTC</th></tr></thead><tbody>__ROWS__</tbody></table></div>
          <div class="total"><span>Total TTC</span><span>__TOTAL__</span></div>
          __SIGNATURE_SECTION__
        </main>
        <script>
        (() => {
          const canvas = document.getElementById('signature');
          if (!canvas) return;
          const context = canvas.getContext('2d');
          const token = '__TOKEN__';
          let drawing = false;
          let hasInk = false;
          const resize = () => {
            const ratio = window.devicePixelRatio || 1;
            const image = canvas.toDataURL();
            canvas.width = canvas.clientWidth * ratio;
            canvas.height = canvas.clientHeight * ratio;
            context.setTransform(ratio, 0, 0, ratio, 0, 0);
            context.lineWidth = 2.5;
            context.lineCap = 'round';
            context.strokeStyle = '#14213d';
            if (hasInk) { const saved = new Image(); saved.onload = () => context.drawImage(saved, 0, 0, canvas.clientWidth, canvas.clientHeight); saved.src = image; }
          };
          const point = event => { const rect = canvas.getBoundingClientRect(); return {x:event.clientX-rect.left,y:event.clientY-rect.top}; };
          canvas.addEventListener('pointerdown', event => { drawing = true; hasInk = true; canvas.setPointerCapture(event.pointerId); const p = point(event); context.beginPath(); context.moveTo(p.x,p.y); });
          canvas.addEventListener('pointermove', event => { if (!drawing) return; const p = point(event); context.lineTo(p.x,p.y); context.stroke(); });
          canvas.addEventListener('pointerup', () => { drawing = false; });
          canvas.addEventListener('pointercancel', () => { drawing = false; });
          document.getElementById('clear').addEventListener('click', () => { context.clearRect(0,0,canvas.width,canvas.height); hasInk = false; });
          document.getElementById('sign').addEventListener('click', async event => {
            const button = event.currentTarget;
            const message = document.getElementById('message');
            if (!hasInk) { message.textContent = 'Veuillez signer dans la zone ci-dessus.'; return; }
            button.disabled = true; message.textContent = '';
            try {
              const response = await fetch('/q/' + encodeURIComponent(token) + '/sign', {method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({signatureBase64:canvas.toDataURL('image/png')})});
              if (!response.ok) { const result = await response.json(); throw new Error(result.message || 'Impossible de signer ce devis.'); }
              document.getElementById('sign-area').innerHTML = '<p class="success">Merci, votre devis a été signé avec succès.</p>';
            } catch (error) { message.textContent = error.message || 'Une erreur est survenue.'; button.disabled = false; }
          });
          resize();
          window.addEventListener('resize', resize);
        })();
        </script></body></html>
        """;
}

public sealed class SignQuoteRequest
{
    [Required, MaxLength(3_000_021)]
    public string SignatureBase64 { get; set; } = string.Empty;
}
