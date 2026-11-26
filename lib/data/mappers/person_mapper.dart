import 'package:xremby/data/dto/person_dto.dart';
import 'package:xremby/data/models/emby_item.dart';

/// Person 映射器
/// 负责 DTO 和 Domain Model 之间的转换
class PersonMapper {
  /// DTO → Domain Model
  static Person toDomain(PersonDto dto) => Person(
      id: dto.id ?? '',
      name: dto.name ?? '',
      role: dto.role,
      type: dto.type,
      primaryImageTag: dto.primaryImageTag,
    );

  /// Domain Model → DTO
  static PersonDto toDto(Person domain) => PersonDto(
      id: domain.id,
      name: domain.name,
      role: domain.role,
      type: domain.type,
      primaryImageTag: domain.primaryImageTag,
    );

  /// 批量转换 DTO → Domain
  static List<Person>? toDomainList(List<PersonDto>? dtoList) => dtoList?.map(toDomain).toList();
}
