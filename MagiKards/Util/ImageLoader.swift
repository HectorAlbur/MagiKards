//
//  ImageLoader.swift
//  MagiKards
//
//  Created by Facultad de Contaduría y Administración on 09/12/26.
//

import UIKit

//Descarga las imágenes de los productos (imagenUrl) y las guarda en memoria
final class ImageLoader {
    static let shared = ImageLoader()

    private let cache = NSCache<NSURL, UIImage>()
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func cachedImage(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async -> UIImage? {
        if let cached = cachedImage(for: url) {
            return cached
        }
        guard let result = try? await session.data(from: url),
              (result.1 as? HTTPURLResponse)?.statusCode == 200,
              let image = UIImage(data: result.0) else {
            return nil
        }
        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}

extension UIImageView {
    /// Muestra el símbolo `placeholder` y, si hay URL, la imagen cuando termine de descargar.
    /// Regresa la tarea para poder cancelarla cuando se reutiliza una celda.
    @discardableResult
    func setImage(from url: URL?, placeholder systemName: String) -> Task<Void, Never>? {
        guard let url else {
            image = UIImage(systemName: systemName)
            return nil
        }
        if let cached = ImageLoader.shared.cachedImage(for: url) {
            image = cached
            return nil
        }
        image = UIImage(systemName: systemName)
        return Task { @MainActor [weak self] in
            guard let image = await ImageLoader.shared.image(for: url),
                  !Task.isCancelled else { return }
            self?.image = image
        }
    }
}
