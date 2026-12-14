using DevisFlash.Api.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace DevisFlash.Api.Data;

public sealed class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<Client> Clients => Set<Client>();
    public DbSet<ServiceItem> ServiceItems => Set<ServiceItem>();
    public DbSet<Quote> Quotes => Set<Quote>();
    public DbSet<QuoteLine> QuoteLines => Set<QuoteLine>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<User>()
            .HasIndex(user => user.Email)
            .IsUnique();
        modelBuilder.Entity<Client>()
            .HasIndex(client => client.UserId);
        modelBuilder.Entity<ServiceItem>()
            .HasIndex(item => item.UserId);
        modelBuilder.Entity<Quote>()
            .HasIndex(quote => quote.UserId);
        modelBuilder.Entity<Quote>()
            .HasIndex(quote => quote.Reference)
            .IsUnique();
        modelBuilder.Entity<Quote>()
            .HasIndex(quote => quote.PublicToken)
            .IsUnique();
        modelBuilder.Entity<Quote>()
            .Property(quote => quote.Status)
            .HasConversion<string>();
        modelBuilder.Entity<Quote>()
            .HasOne(quote => quote.User)
            .WithMany(user => user.Quotes)
            .HasForeignKey(quote => quote.UserId)
            .OnDelete(DeleteBehavior.Cascade);
        modelBuilder.Entity<Client>()
            .HasOne(client => client.User)
            .WithMany(user => user.Clients)
            .HasForeignKey(client => client.UserId)
            .OnDelete(DeleteBehavior.Cascade);
        modelBuilder.Entity<ServiceItem>()
            .HasOne(item => item.User)
            .WithMany(user => user.ServiceItems)
            .HasForeignKey(item => item.UserId)
            .OnDelete(DeleteBehavior.Cascade);
        modelBuilder.Entity<Quote>()
            .HasOne(quote => quote.Client)
            .WithMany(client => client.Quotes)
            .HasForeignKey(quote => quote.ClientId)
            .OnDelete(DeleteBehavior.Restrict);
        modelBuilder.Entity<Quote>()
            .HasMany(quote => quote.Lines)
            .WithOne(line => line.Quote)
            .HasForeignKey(line => line.QuoteId)
            .OnDelete(DeleteBehavior.Cascade);
    }

    public static async Task EnsureLegacyUserSchemaAsync(AppDbContext db)
    {
        await db.Database.ExecuteSqlRawAsync(
            """
            CREATE TABLE IF NOT EXISTS "Users" (
                "Id" INTEGER NOT NULL CONSTRAINT "PK_Users" PRIMARY KEY AUTOINCREMENT,
                "FullName" TEXT NOT NULL,
                "CompanyName" TEXT NOT NULL,
                "Email" TEXT NOT NULL,
                "Phone" TEXT NOT NULL,
                "PasswordHash" TEXT NOT NULL,
                "CreatedAt" TEXT NOT NULL
            )
            """);

        if (!await HasColumnAsync(db, "Users", "Address"))
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Users" ADD COLUMN "Address" TEXT NULL""");
        if (!await HasColumnAsync(db, "Users", "TaxId"))
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Users" ADD COLUMN "TaxId" TEXT NULL""");
        if (!await HasColumnAsync(db, "Users", "Currency"))
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Users" ADD COLUMN "Currency" TEXT NOT NULL DEFAULT '€'""");
        if (!await HasColumnAsync(db, "Users", "PaymentTerms"))
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Users" ADD COLUMN "PaymentTerms" TEXT NULL""");
        if (!await HasColumnAsync(db, "QuoteLines", "Unit"))
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "QuoteLines" ADD COLUMN "Unit" TEXT NOT NULL DEFAULT 'unité'""");

        var clientsNeedUserId = !await HasColumnAsync(db, "Clients", "UserId");
        var serviceItemsNeedUserId = !await HasColumnAsync(db, "ServiceItems", "UserId");
        var quotesNeedUserId = !await HasColumnAsync(db, "Quotes", "UserId");

        if (clientsNeedUserId)
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Clients" ADD COLUMN "UserId" INTEGER NOT NULL DEFAULT 1""");
        if (serviceItemsNeedUserId)
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "ServiceItems" ADD COLUMN "UserId" INTEGER NOT NULL DEFAULT 1""");
        if (quotesNeedUserId)
            await db.Database.ExecuteSqlRawAsync(
                """ALTER TABLE "Quotes" ADD COLUMN "UserId" INTEGER NOT NULL DEFAULT 1""");

        await db.Database.ExecuteSqlRawAsync(
            """CREATE UNIQUE INDEX IF NOT EXISTS "IX_Users_Email" ON "Users" ("Email")""");
        await db.Database.ExecuteSqlRawAsync(
            """CREATE INDEX IF NOT EXISTS "IX_Clients_UserId" ON "Clients" ("UserId")""");
        await db.Database.ExecuteSqlRawAsync(
            """CREATE INDEX IF NOT EXISTS "IX_ServiceItems_UserId" ON "ServiceItems" ("UserId")""");
        await db.Database.ExecuteSqlRawAsync(
            """CREATE INDEX IF NOT EXISTS "IX_Quotes_UserId" ON "Quotes" ("UserId")""");

        var demoUser = await EnsureDemoUserAsync(db);
        if (clientsNeedUserId)
            await db.Database.ExecuteSqlInterpolatedAsync(
                $"""UPDATE "Clients" SET "UserId" = {demoUser.Id}""");
        if (serviceItemsNeedUserId)
            await db.Database.ExecuteSqlInterpolatedAsync(
                $"""UPDATE "ServiceItems" SET "UserId" = {demoUser.Id}""");
        if (quotesNeedUserId)
            await db.Database.ExecuteSqlInterpolatedAsync(
                $"""UPDATE "Quotes" SET "UserId" = {demoUser.Id}""");
    }

    public static async Task SeedAsync(AppDbContext db)
    {
        var demoUser = await EnsureDemoUserAsync(db);

        if (!await db.Clients.AnyAsync(client => client.UserId == demoUser.Id))
        {
            db.Clients.AddRange(
                new Client
                {
                    UserId = demoUser.Id,
                    FullName = "Sophie Martin",
                    Phone = "06 12 34 56 78",
                    Email = "sophie.martin@example.com",
                    Address = "12 rue des Artisans, 75011 Paris"
                },
                new Client
                {
                    UserId = demoUser.Id,
                    FullName = "Lucas Bernard",
                    Phone = "06 98 76 54 32",
                    Email = "lucas.bernard@example.com",
                    Address = "8 avenue Victor Hugo, 69002 Lyon"
                });
        }

        if (!await db.ServiceItems.AnyAsync(item => item.UserId == demoUser.Id))
        {
            db.ServiceItems.AddRange(
                new ServiceItem
                {
                    UserId = demoUser.Id,
                    Title = "Main-d'œuvre",
                    Description = "Intervention et travaux",
                    UnitPriceHT = 55,
                    DefaultVatRate = 20,
                    Unit = "heure"
                },
                new ServiceItem
                {
                    UserId = demoUser.Id,
                    Title = "Déplacement",
                    Description = "Forfait de déplacement",
                    UnitPriceHT = 35,
                    DefaultVatRate = 20,
                    Unit = "forfait"
                },
                new ServiceItem
                {
                    UserId = demoUser.Id,
                    Title = "Peinture intérieure",
                    Description = "Préparation et peinture",
                    UnitPriceHT = 28,
                    DefaultVatRate = 20,
                    Unit = "m²"
                });
        }

        await db.SaveChangesAsync();
    }

    private static async Task<User> EnsureDemoUserAsync(AppDbContext db)
    {
        const string email = "demo@devisflash.app";
        var user = await db.Users.FirstOrDefaultAsync(item => item.Email == email);
        if (user is not null)
        {
            user.CompanyName = string.IsNullOrWhiteSpace(user.CompanyName)
                ? "Atelier Martin — Démonstration"
                : user.CompanyName;
            user.FullName = string.IsNullOrWhiteSpace(user.FullName) ? "Artisan Démo" : user.FullName;
            user.Phone = string.IsNullOrWhiteSpace(user.Phone) ? "06 12 34 56 78" : user.Phone;
            user.Address ??= "14 rue des Artisans, 75011 Paris";
            user.TaxId ??= "SIRET 123 456 789 00012 (démo)";
            user.Currency = string.IsNullOrWhiteSpace(user.Currency) ? "€" : user.Currency;
            user.PaymentTerms ??=
                "Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.";
            await db.SaveChangesAsync();
            return user;
        }

        user = new User
        {
            FullName = "Artisan Démo",
            CompanyName = "Atelier Martin — Démonstration",
            Email = email,
            Phone = "06 12 34 56 78",
            Address = "14 rue des Artisans, 75011 Paris",
            TaxId = "SIRET 123 456 789 00012 (démo)",
            Currency = "€",
            PaymentTerms = "Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.",
            CreatedAt = DateTime.UtcNow
        };
        user.PasswordHash = new PasswordHasher<User>()
            .HashPassword(user, "Demo1234!");
        db.Users.Add(user);
        await db.SaveChangesAsync();
        return user;
    }

    private static async Task<bool> HasColumnAsync(
        AppDbContext db,
        string tableName,
        string columnName)
    {
        var connection = db.Database.GetDbConnection();
        var wasClosed = connection.State != System.Data.ConnectionState.Open;
        if (wasClosed)
            await connection.OpenAsync();

        try
        {
            await using var command = connection.CreateCommand();
            command.CommandText = $"PRAGMA table_info(\"{tableName}\")";
            await using var reader = await command.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                if (string.Equals(reader.GetString(1), columnName, StringComparison.OrdinalIgnoreCase))
                    return true;
            }

            return false;
        }
        finally
        {
            if (wasClosed)
                await connection.CloseAsync();
        }
    }
}
