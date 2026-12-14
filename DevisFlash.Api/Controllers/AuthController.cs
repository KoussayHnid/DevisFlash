using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using DevisFlash.Api.Data;
using DevisFlash.Api.DTOs;
using DevisFlash.Api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

namespace DevisFlash.Api.Controllers;

[ApiController]
[Route("api/auth")]
public sealed class AuthController(
    AppDbContext db,
    IConfiguration configuration,
    IPasswordHasher<User> passwordHasher) : ControllerBase
{
    [HttpPost("register")]
    [AllowAnonymous]
    public async Task<ActionResult<AuthResponse>> Register(
        RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var email = NormalizeEmail(request.Email);
        if (await db.Users.AnyAsync(user => user.Email == email, cancellationToken))
            return Conflict(new { message = "Cette adresse e-mail est déjà utilisée." });

        var user = new User
        {
            FullName = request.FullName.Trim(),
            CompanyName = request.CompanyName.Trim(),
            Email = email,
            Phone = request.Phone.Trim(),
            CreatedAt = DateTime.UtcNow
        };
        user.PasswordHash = passwordHasher.HashPassword(user, request.Password);
        db.Users.Add(user);
        await db.SaveChangesAsync(cancellationToken);

        return Ok(CreateResponse(user));
    }

    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<ActionResult<AuthResponse>> Login(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var email = NormalizeEmail(request.Email);
        var user = await db.Users.FirstOrDefaultAsync(
            item => item.Email == email,
            cancellationToken);
        if (user is null
            || passwordHasher.VerifyHashedPassword(user, user.PasswordHash, request.Password)
                == PasswordVerificationResult.Failed)
            return Unauthorized(new { message = "Adresse e-mail ou mot de passe invalide." });

        return Ok(CreateResponse(user));
    }

    [HttpGet("profile")]
    [Authorize]
    public async Task<ActionResult<UserDto>> GetProfile(CancellationToken cancellationToken)
    {
        var user = await db.Users.AsNoTracking()
            .FirstOrDefaultAsync(item => item.Id == CurrentUserId, cancellationToken);
        return user is null ? NotFound() : Ok(ToDto(user));
    }

    [HttpPut("profile")]
    [Authorize]
    public async Task<ActionResult<UserDto>> UpdateProfile(
        UpdateProfileRequest request,
        CancellationToken cancellationToken)
    {
        var user = await db.Users.FirstOrDefaultAsync(
            item => item.Id == CurrentUserId,
            cancellationToken);
        if (user is null)
            return NotFound();

        var email = NormalizeEmail(request.Email);
        if (await db.Users.AnyAsync(
                item => item.Id != user.Id && item.Email == email,
                cancellationToken))
            return Conflict(new { message = "Cette adresse e-mail est déjà utilisée." });

        user.FullName = request.FullName.Trim();
        user.CompanyName = request.CompanyName.Trim();
        user.Email = email;
        user.Phone = request.Phone.Trim();
        user.Address = request.Address.Trim();
        user.TaxId = request.TaxId.Trim();
        user.Currency = request.Currency.Trim();
        user.PaymentTerms = request.PaymentTerms.Trim();
        await db.SaveChangesAsync(cancellationToken);
        return Ok(ToDto(user));
    }

    private AuthResponse CreateResponse(User user)
    {
        var key = configuration["Jwt:Key"]
            ?? throw new InvalidOperationException("La clé JWT Jwt:Key doit être configurée.");
        var issuer = configuration["Jwt:Issuer"];
        var audience = configuration["Jwt:Audience"];
        var now = DateTime.UtcNow;
        var claims = new[]
        {
            new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new Claim(ClaimTypes.Name, user.FullName),
            new Claim(ClaimTypes.Email, user.Email),
            new Claim("companyName", user.CompanyName)
        };
        var credentials = new SigningCredentials(
            new SymmetricSecurityKey(Encoding.UTF8.GetBytes(key)),
            SecurityAlgorithms.HmacSha256);
        var jwt = new JwtSecurityToken(
            issuer,
            audience,
            claims,
            now,
            now.AddDays(7),
            credentials);

        return new AuthResponse
        {
            Token = new JwtSecurityTokenHandler().WriteToken(jwt),
            User = ToDto(user)
        };
    }

    private static UserDto ToDto(User user) => new()
    {
        Id = user.Id,
        FullName = user.FullName,
        CompanyName = user.CompanyName,
        Email = user.Email,
        Phone = user.Phone,
        Address = user.Address,
        TaxId = user.TaxId,
        Currency = user.Currency,
        PaymentTerms = user.PaymentTerms,
        CreatedAt = user.CreatedAt
    };

    private static string NormalizeEmail(string email) => email.Trim().ToLowerInvariant();

    private int CurrentUserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
}
