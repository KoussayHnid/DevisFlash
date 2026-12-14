using System.Security.Claims;
using DevisFlash.Api.Data;
using DevisFlash.Api.DTOs;
using DevisFlash.Api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevisFlash.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/clients")]
public sealed class ClientsController(AppDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IEnumerable<ClientDto>>> GetAll(CancellationToken cancellationToken)
    {
        var clients = await db.Clients.AsNoTracking().OrderBy(client => client.FullName)
            .Where(client => client.UserId == CurrentUserId)
            .ToListAsync(cancellationToken);
        return Ok(clients.Select(ToDto));
    }

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ClientDto>> GetById(int id, CancellationToken cancellationToken)
    {
        var client = await db.Clients.AsNoTracking().FirstOrDefaultAsync(
            client => client.Id == id && client.UserId == CurrentUserId,
            cancellationToken);
        return client is null ? NotFound() : Ok(ToDto(client));
    }

    [HttpPost]
    public async Task<ActionResult<ClientDto>> Create(ClientRequest request, CancellationToken cancellationToken)
    {
        var client = new Client { UserId = CurrentUserId };
        UpdateEntity(client, request);
        db.Clients.Add(client);
        await db.SaveChangesAsync(cancellationToken);
        return CreatedAtAction(nameof(GetById), new { id = client.Id }, ToDto(client));
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, ClientRequest request, CancellationToken cancellationToken)
    {
        var client = await db.Clients.FirstOrDefaultAsync(
            item => item.Id == id && item.UserId == CurrentUserId,
            cancellationToken);
        if (client is null)
            return NotFound();

        UpdateEntity(client, request);
        await db.SaveChangesAsync(cancellationToken);
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        var client = await db.Clients.FirstOrDefaultAsync(
            item => item.Id == id && item.UserId == CurrentUserId,
            cancellationToken);
        if (client is null)
            return NotFound();
        if (await db.Quotes.AnyAsync(
                quote => quote.ClientId == id && quote.UserId == CurrentUserId,
                cancellationToken))
            return Conflict(new { message = "Un client associé à un devis ne peut pas être supprimé." });

        db.Clients.Remove(client);
        await db.SaveChangesAsync(cancellationToken);
        return NoContent();
    }

    private static ClientDto ToDto(Client client) => new()
    {
        Id = client.Id,
        FullName = client.FullName,
        Phone = client.Phone,
        Email = client.Email,
        Address = client.Address
    };

    private static void UpdateEntity(Client client, ClientRequest request)
    {
        client.FullName = request.FullName.Trim();
        client.Phone = request.Phone.Trim();
        client.Email = request.Email.Trim();
        client.Address = request.Address.Trim();
    }

    private int CurrentUserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
}
