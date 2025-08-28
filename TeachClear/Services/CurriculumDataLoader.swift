
import Foundation

protocol CurriculumDataLoaderProtocol {
    func loadCurriculum() async throws -> [PhysicsDomain]
}

class JSONCurriculumDataLoader: CurriculumDataLoaderProtocol {
    func loadCurriculum() async throws -> [PhysicsDomain] {
        guard let url = Bundle.main.url(forResource: "physics_curriculum", withExtension: "json") else {
            throw CurriculumLoadingError.fileNotFound
        }
        
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        return try decoder.decode([PhysicsDomain].self, from: data)
    }
    
    enum CurriculumLoadingError: Error, LocalizedError {
        case fileNotFound
        case decodingFailed(Error)
        
        var errorDescription: String? {
            switch self {
            case .fileNotFound: return "Curriculum JSON file not found."
            case .decodingFailed(let error): return "Failed to decode curriculum data: \(error.localizedDescription)"
            }
        }
    }
}
