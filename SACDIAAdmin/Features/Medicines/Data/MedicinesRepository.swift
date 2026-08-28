import Foundation

protocol MedicinesRepository: Sendable {
    func listMedicines() async throws -> [Medicine]
    func createMedicine(_ draft: MedicineDraft) async throws -> Medicine
    func updateMedicine(
        id: Medicine.ID,
        draft: MedicineDraft,
        original: MedicineDraft
    ) async throws -> Medicine
    func deactivateMedicine(id: Medicine.ID) async throws -> Medicine
}

enum MedicinesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableMedicinesRepository: MedicinesRepository {
    func listMedicines() async throws -> [Medicine] {
        throw MedicinesBoundaryError.administrativeSessionUnavailable
    }

    func createMedicine(_ draft: MedicineDraft) async throws -> Medicine {
        throw MedicinesBoundaryError.administrativeSessionUnavailable
    }

    func updateMedicine(
        id: Medicine.ID,
        draft: MedicineDraft,
        original: MedicineDraft
    ) async throws -> Medicine {
        throw MedicinesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateMedicine(id: Medicine.ID) async throws -> Medicine {
        throw MedicinesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPMedicinesRepository: MedicinesRepository {
    private let client: APIClient
    private let tokenProvider: any AdminAccessTokenProviding
    private let authorizedClient: AuthorizedAPIClient?

    init(client: APIClient, tokenProvider: any AdminAccessTokenProviding) {
        self.client = client
        self.tokenProvider = tokenProvider
        authorizedClient = nil
    }

    init(authorizedClient: AuthorizedAPIClient) {
        client = authorizedClient.client
        tokenProvider = authorizedClient.session
        self.authorizedClient = authorizedClient
    }

    func listMedicines() async throws -> [Medicine] {
        let envelope: APIEnvelope<[MedicineDTO]> = try await execute(
            MedicinesEndpoint.list,
            as: APIEnvelope<[MedicineDTO]>.self
        )
        return envelope.data.map(Medicine.init(dto:))
    }

    func createMedicine(_ draft: MedicineDraft) async throws -> Medicine {
        let envelope: APIEnvelope<MedicineDTO> = try await execute(
            try MedicinesEndpoint.create(draft),
            as: APIEnvelope<MedicineDTO>.self
        )
        return Medicine(dto: envelope.data)
    }

    func updateMedicine(
        id: Medicine.ID,
        draft: MedicineDraft,
        original: MedicineDraft
    ) async throws -> Medicine {
        let envelope: APIEnvelope<MedicineDTO> = try await execute(
            try MedicinesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<MedicineDTO>.self
        )
        return Medicine(dto: envelope.data)
    }

    func deactivateMedicine(id: Medicine.ID) async throws -> Medicine {
        let envelope: APIEnvelope<MedicineDTO> = try await execute(
            MedicinesEndpoint.deactivate(id: id),
            as: APIEnvelope<MedicineDTO>.self
        )
        return Medicine(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw MedicinesBoundaryError.administrativeSessionUnavailable
        }
        return token
    }

    private func execute<Response: Decodable & Sendable>(
        _ endpoint: APIEndpoint,
        as type: Response.Type
    ) async throws -> Response {
        if let authorizedClient {
            return try await authorizedClient.execute(endpoint, as: type)
        }
        return try await client.execute(
            endpoint,
            accessToken: try await requiredToken(),
            as: type
        )
    }
}
