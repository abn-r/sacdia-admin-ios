import Foundation
import Testing
@testable import SACDIAAdmin

struct APIErrorTests {
    @Test
    func mapsProductionConflictEnvelopeWithoutInventedViolations() throws {
        let error = APIError.fromResponse(statusCode: 409, data: try fixture(named: "validation-error-production"))

        #expect(error.kind == .conflict)
        #expect(error.code == "COUNTRY_ABBREVIATION_CONFLICT")
        #expect(error.message == "La abreviatura ya está en uso.")
        #expect(error.fieldViolations.isEmpty)
    }

    @Test
    func normalizesNestedDevelopmentValidationMessagesWithoutLosingConstraints() throws {
        let error = APIError.fromResponse(statusCode: 400, data: try fixture(named: "validation-error-development"))

        #expect(error.kind == .badRequest)
        #expect(error.message == "La solicitud contiene campos inválidos.\nRevisa los errores de validación.")
        #expect(error.fieldViolations == [
            FieldViolation(field: nil, message: "La solicitud contiene campos inválidos."),
            FieldViolation(field: nil, message: "Revisa los errores de validación."),
            FieldViolation(field: "country.abbreviation", message: "La abreviatura es obligatoria."),
            FieldViolation(field: "country.abbreviation", message: "La abreviatura debe usar letras mayúsculas."),
            FieldViolation(field: "name", message: "El nombre es obligatorio.")
        ])
    }

    @Test
    func mapsNotFoundToAnExplicitTransportKind() {
        let error = APIError.fromResponse(statusCode: 404, data: Data("{}".utf8))

        #expect(error.kind == .notFound)
    }

    @Test
    func mapsMalformedSuccessPayloadToDecodingError() {
        let error = APIError.decoding(DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Malformed payload")))

        #expect(error.kind == .decoding)
        #expect(error.statusCode == nil)
    }

    private func fixture(named name: String) throws -> Data {
        final class BundleMarker {}
        let bundle = Bundle(for: BundleMarker.self)
        let url = try #require(bundle.url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }
}
