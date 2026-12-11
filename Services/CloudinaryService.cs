using CloudinaryDotNet;
using CloudinaryDotNet.Actions;
using Microsoft.Extensions.Options;
using SMProfile.WebAPI.Interfaces;
using SMProfile.WebAPI.Utils;

namespace SMProfile.WebAPI.Services;

public class CloudinaryService : IImageService
{
    private readonly Cloudinary? _cloudinary;

    public CloudinaryService(IOptions<CloudinarySettings> config)
    {
        var settings = config.Value;
        if (!string.IsNullOrWhiteSpace(settings.CloudName)
            && !string.IsNullOrWhiteSpace(settings.ApiKey)
            && !string.IsNullOrWhiteSpace(settings.ApiSecret))
        {
            var acc = new Account(settings.CloudName, settings.ApiKey, settings.ApiSecret);
            _cloudinary = new Cloudinary(acc);
        }
    }

    public async Task<string?> UploadImageAsync(IFormFile file)
    {
        if (file == null || file.Length == 0) return null;

        if (_cloudinary is null)
            throw new InvalidOperationException("Cloudinary não configurado. Informe CapaUrl ou configure Cloudinary:CloudName, ApiKey e ApiSecret.");

        await using var stream = file.OpenReadStream();
        var uploadParams = new ImageUploadParams
        {
            File = new FileDescription(file.FileName, stream),
            Folder = "sm-profiles/capas"
        };

        var result = await _cloudinary.UploadAsync(uploadParams);
        return result.SecureUrl?.ToString();
    }
}