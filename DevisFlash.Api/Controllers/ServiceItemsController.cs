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
[Route("api/serviceitems")]
public sealed class ServiceItemsController(AppDbContext db) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IEnumerable<ServiceItemDto>>> GetAll(CancellationToken cancellationToken)
    {
        var items = await db.ServiceItems.AsNoTracking().OrderBy(item => item.Title)
            .Where(item => item.UserId == CurrentUserId)
            .ToListAsync(cancellationToken);
        return Ok(items.Select(ToDto));
    }

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ServiceItemDto>> GetById(int id, CancellationToken cancellationToken)
    {
        var item = await db.ServiceItems.AsNoTracking().FirstOrDefaultAsync(
            item => item.Id == id && item.UserId == CurrentUserId,
            cancellationToken);
        return item is null ? NotFound() : Ok(ToDto(item));
    }

    [HttpPost]
    public async Task<ActionResult<ServiceItemDto>> Create(ServiceItemRequest request, CancellationToken cancellationToken)
    {
        var item = new ServiceItem { UserId = CurrentUserId };
        UpdateEntity(item, request);
        db.ServiceItems.Add(item);
        await db.SaveChangesAsync(cancellationToken);
        return CreatedAtAction(nameof(GetById), new { id = item.Id }, ToDto(item));
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, ServiceItemRequest request, CancellationToken cancellationToken)
    {
        var item = await db.ServiceItems.FirstOrDefaultAsync(
            service => service.Id == id && service.UserId == CurrentUserId,
            cancellationToken);
        if (item is null)
            return NotFound();

        UpdateEntity(item, request);
        await db.SaveChangesAsync(cancellationToken);
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        var item = await db.ServiceItems.FirstOrDefaultAsync(
            service => service.Id == id && service.UserId == CurrentUserId,
            cancellationToken);
        if (item is null)
            return NotFound();
        db.ServiceItems.Remove(item);
        await db.SaveChangesAsync(cancellationToken);
        return NoContent();
    }

    private static ServiceItemDto ToDto(ServiceItem item) => new()
    {
        Id = item.Id,
        Title = item.Title,
        Description = item.Description,
        UnitPriceHT = item.UnitPriceHT,
        DefaultVatRate = item.DefaultVatRate,
        Unit = item.Unit
    };

    private static void UpdateEntity(ServiceItem item, ServiceItemRequest request)
    {
        item.Title = request.Title.Trim();
        item.Description = request.Description.Trim();
        item.UnitPriceHT = request.UnitPriceHT;
        item.DefaultVatRate = request.DefaultVatRate;
        item.Unit = request.Unit.Trim();
    }

    private int CurrentUserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
}
