import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/entities/group_invite_request.dart';
import '../../domain/entities/safety_status_record.dart';
import '../../domain/entities/group_qr_code.dart';
import '../../domain/repositories/group_repository.dart';
import '../../data/services/group_qr_service.dart';
import '../../data/services/group_safety_status_service.dart';
import '../../data/services/group_location_service.dart';
import '../../../multi_location/domain/entities/saved_location.dart';

// ==================== EVENTS ====================

abstract class GroupEvent extends Equatable {
  const GroupEvent();

  @override
  List<Object?> get props => [];
}

// Grup işlemleri
class LoadUserGroups extends GroupEvent {
  final String userId;
  const LoadUserGroups(this.userId);
  @override
  List<Object?> get props => [userId];
}

class CreateGroup extends GroupEvent {
  final String name;
  final String description;
  final String adminId;
  final String adminName;
  final GroupSettings settings;
  const CreateGroup({
    required this.name,
    required this.description,
    required this.adminId,
    required this.adminName,
    required this.settings,
  });
  @override
  List<Object?> get props => [name, description, adminId, adminName, settings];
}

class LoadGroupDetails extends GroupEvent {
  final String groupId;
  const LoadGroupDetails(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

class UpdateGroupSettings extends GroupEvent {
  final String groupId;
  final GroupSettings settings;
  final String adminId;
  const UpdateGroupSettings({
    required this.groupId,
    required this.settings,
    required this.adminId,
  });
  @override
  List<Object?> get props => [groupId, settings, adminId];
}

class UpdateGroupInfo extends GroupEvent {
  final String groupId;
  final String name;
  final String description;
  final String adminId;
  const UpdateGroupInfo({
    required this.groupId,
    required this.name,
    required this.description,
    required this.adminId,
  });
  @override
  List<Object?> get props => [groupId, name, description, adminId];
}

class DeleteGroup extends GroupEvent {
  final String groupId;
  final String adminId;
  const DeleteGroup({
    required this.groupId,
    required this.adminId,
  });
  @override
  List<Object?> get props => [groupId, adminId];
}

// QR Kod işlemleri
class GenerateQRCode extends GroupEvent {
  final String groupId;
  final String adminId;
  const GenerateQRCode({
    required this.groupId,
    required this.adminId,
  });
  @override
  List<Object?> get props => [groupId, adminId];
}

class LoadQRCode extends GroupEvent {
  final String groupId;
  const LoadQRCode(this.groupId);
  @override
  List<Object?> get props => [groupId];
}

// Davet işlemleri
class LoadPendingInvites extends GroupEvent {
  final String groupId;
  final String adminId;
  const LoadPendingInvites({
    required this.groupId,
    required this.adminId,
  });
  @override
  List<Object?> get props => [groupId, adminId];
}

class ApproveInvite extends GroupEvent {
  final String requestId;
  final String adminId;
  final String? groupId; // Grup detaylarını yeniden yüklemek için
  const ApproveInvite({
    required this.requestId,
    required this.adminId,
    this.groupId,
  });
  @override
  List<Object?> get props => [requestId, adminId, groupId];
}

class RejectInvite extends GroupEvent {
  final String requestId;
  final String adminId;
  final String? reason;
  final String? groupId; // Grup detaylarını yeniden yüklemek için
  const RejectInvite({
    required this.requestId,
    required this.adminId,
    this.reason,
    this.groupId,
  });
  @override
  List<Object?> get props => [requestId, adminId, reason, groupId];
}

// Güvenlik durumu
class ReportSafetyStatus extends GroupEvent {
  final String groupId;
  final String memberId;
  final String memberName;
  final SafetyStatus status;
  final String? earthquakeId;
  const ReportSafetyStatus({
    required this.groupId,
    required this.memberId,
    required this.memberName,
    required this.status,
    this.earthquakeId,
  });
  @override
  List<Object?> get props =>
      [groupId, memberId, memberName, status, earthquakeId];
}

class LoadSafetyStatusHistory extends GroupEvent {
  final String groupId;
  final int days;
  const LoadSafetyStatusHistory({
    required this.groupId,
    this.days = 10,
  });
  @override
  List<Object?> get props => [groupId, days];
}

// Konum işlemleri
class SetGroupLocation extends GroupEvent {
  final String groupId;
  final String memberId;
  final String locationId;
  const SetGroupLocation({
    required this.groupId,
    required this.memberId,
    required this.locationId,
  });
  @override
  List<Object?> get props => [groupId, memberId, locationId];
}

class LoadGroupLocation extends GroupEvent {
  final String groupId;
  final String memberId;
  const LoadGroupLocation({
    required this.groupId,
    required this.memberId,
  });
  @override
  List<Object?> get props => [groupId, memberId];
}

// ==================== STATES ====================

abstract class GroupState extends Equatable {
  const GroupState();

  @override
  List<Object?> get props => [];
}

class GroupInitial extends GroupState {}

class GroupLoading extends GroupState {}

class GroupsLoaded extends GroupState {
  final List<FamilyGroup> groups;
  const GroupsLoaded(this.groups);
  @override
  List<Object?> get props => [groups];
}

class GroupDetailsLoaded extends GroupState {
  final FamilyGroup group;
  final List<SafetyStatusRecord> safetyHistory;
  final GroupQRCode? qrCode;
  final List<GroupInviteRequest> pendingInvites;
  final Map<String, SavedLocation?> memberLocations;
  const GroupDetailsLoaded({
    required this.group,
    this.safetyHistory = const [],
    this.qrCode,
    this.pendingInvites = const [],
    this.memberLocations = const {},
  });
  @override
  List<Object?> get props =>
      [group, safetyHistory, qrCode, pendingInvites, memberLocations];
}

class QRCodeGenerated extends GroupState {
  final GroupQRCode qrCode;
  const QRCodeGenerated(this.qrCode);
  @override
  List<Object?> get props => [qrCode];
}

class SafetyStatusReported extends GroupState {
  final SafetyStatusRecord record;
  const SafetyStatusReported(this.record);
  @override
  List<Object?> get props => [record];
}

class GroupError extends GroupState {
  final String message;
  const GroupError(this.message);
  @override
  List<Object?> get props => [message];
}

class GroupSuccess extends GroupState {
  final String message;
  const GroupSuccess(this.message);
  @override
  List<Object?> get props => [message];
}

// ==================== BLOC ====================

class GroupBloc extends Bloc<GroupEvent, GroupState> {
  final GroupRepository _repository;
  final GroupQRService _qrService;
  final GroupSafetyStatusService _safetyService;
  final GroupLocationService _locationService;

  GroupBloc({
    required GroupRepository repository,
    required GroupQRService qrService,
    required GroupSafetyStatusService safetyService,
    required GroupLocationService locationService,
  })  : _repository = repository,
        _qrService = qrService,
        _safetyService = safetyService,
        _locationService = locationService,
        super(GroupInitial()) {
    on<LoadUserGroups>(_onLoadUserGroups);
    on<CreateGroup>(_onCreateGroup);
    on<LoadGroupDetails>(_onLoadGroupDetails);
    on<UpdateGroupSettings>(_onUpdateGroupSettings);
    on<UpdateGroupInfo>(_onUpdateGroupInfo);
    on<GenerateQRCode>(_onGenerateQRCode);
    on<LoadQRCode>(_onLoadQRCode);
    on<LoadPendingInvites>(_onLoadPendingInvites);
    on<ApproveInvite>(_onApproveInvite);
    on<RejectInvite>(_onRejectInvite);
    on<ReportSafetyStatus>(_onReportSafetyStatus);
    on<LoadSafetyStatusHistory>(_onLoadSafetyStatusHistory);
    on<SetGroupLocation>(_onSetGroupLocation);
    on<LoadGroupLocation>(_onLoadGroupLocation);
    on<DeleteGroup>(_onDeleteGroup);
  }

  Future<void> _onLoadUserGroups(
    LoadUserGroups event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      // Eğer userId boşsa, direkt boş liste döndür
      if (event.userId.isEmpty) {
        emit(GroupsLoaded([]));
        return;
      }

      final groups = await _repository.getUserGroups(event.userId);
      emit(GroupsLoaded(groups));
    } catch (e) {
      // Hata durumunda detaylı log
      if (kDebugMode) {
        print('❌ Grup yükleme hatası: $e');
      }
      emit(GroupError('Gruplar yüklenemedi: ${e.toString()}'));
    }
  }

  Future<void> _onCreateGroup(
    CreateGroup event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      await _repository.createGroup(
        name: event.name,
        description: event.description,
        adminId: event.adminId,
        adminName: event.adminName,
        settings: event.settings,
      );
      emit(GroupSuccess('Grup oluşturuldu'));
      // Grupları yeniden yükle
      add(LoadUserGroups(event.adminId));
    } catch (e) {
      emit(GroupError('Grup oluşturulamadı: $e'));
    }
  }

  Future<void> _onLoadGroupDetails(
    LoadGroupDetails event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final group = await _repository.getGroupById(event.groupId);
      if (group == null) {
        emit(GroupError('Grup bulunamadı'));
        return;
      }

      // Güvenlik durumu geçmişi
      final safetyHistory = await _safetyService.getSafetyStatusHistory(
        groupId: event.groupId,
        days: 10,
      );

      // QR kod (sadece admin için)
      GroupQRCode? qrCode;
      try {
        qrCode = await _qrService.getOrGenerateQRCode(
          groupId: event.groupId,
          adminId: group.adminId,
        );
      } catch (_) {
        // Admin değilse veya hata varsa null
        qrCode = null;
      }

      // Bekleyen davetler (sadece admin için)
      List<GroupInviteRequest> pendingInvites = [];
      try {
        final invites = await _repository.getPendingInvites(
          event.groupId,
          group.adminId,
        );
        pendingInvites = invites;
      } catch (_) {
        // Admin değilse hata verme
      }

      // Üye konumları
      final memberLocations = await _locationService.getGroupMembersLocations(
        groupId: event.groupId,
      );

      emit(GroupDetailsLoaded(
        group: group,
        safetyHistory: safetyHistory,
        qrCode: qrCode,
        pendingInvites: pendingInvites,
        memberLocations: memberLocations,
      ));
    } catch (e) {
      emit(GroupError('Grup detayları yüklenemedi: $e'));
    }
  }

  Future<void> _onUpdateGroupSettings(
    UpdateGroupSettings event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _repository.updateGroupSettings(
        groupId: event.groupId,
        settings: event.settings,
        adminId: event.adminId,
      );
      if (success) {
        emit(GroupSuccess('Grup ayarları güncellendi'));
        add(LoadGroupDetails(event.groupId));
      } else {
        emit(GroupError('Grup ayarları güncellenemedi'));
      }
    } catch (e) {
      emit(GroupError('Grup ayarları güncellenemedi: $e'));
    }
  }

  Future<void> _onUpdateGroupInfo(
    UpdateGroupInfo event,
    Emitter<GroupState> emit,
  ) async {
    try {
      final group = await _repository.getGroupById(event.groupId);
      if (group == null) {
        emit(GroupError('Grup bulunamadı'));
        return;
      }

      // Grup bilgilerini güncelle
      final updatedGroup = FamilyGroup(
        id: group.id,
        name: event.name,
        description: event.description,
        adminId: group.adminId,
        members: group.members,
        createdAt: group.createdAt,
        isActive: group.isActive,
        settings: group.settings,
      );

      final success = await _repository.updateGroup(updatedGroup);

      if (success) {
        // Grup detaylarını yeniden yükle
        add(LoadGroupDetails(event.groupId));
        emit(GroupSuccess('Grup bilgileri güncellendi'));
      } else {
        emit(GroupError('Grup bilgileri güncellenemedi'));
      }
    } catch (e) {
      emit(GroupError('Grup bilgileri güncellenemedi: $e'));
    }
  }

  Future<void> _onGenerateQRCode(
    GenerateQRCode event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final qrCode = await _qrService.getOrGenerateQRCode(
        groupId: event.groupId,
        adminId: event.adminId,
      );
      emit(QRCodeGenerated(qrCode));
    } catch (e) {
      emit(GroupError('QR kod oluşturulamadı: $e'));
    }
  }

  Future<void> _onLoadQRCode(
    LoadQRCode event,
    Emitter<GroupState> emit,
  ) async {
    try {
      final group = await _repository.getGroupById(event.groupId);
      if (group == null) return;

      final qrCode = await _qrService.getOrGenerateQRCode(
        groupId: event.groupId,
        adminId: group.adminId,
      );
      emit(QRCodeGenerated(qrCode));
    } catch (e) {
      emit(GroupError('QR kod yüklenemedi: $e'));
    }
  }

  Future<void> _onLoadPendingInvites(
    LoadPendingInvites event,
    Emitter<GroupState> emit,
  ) async {
    try {
      final invites = await _repository.getPendingInvites(
        event.groupId,
        event.adminId,
      );
      
      // Mevcut state'i güncelle (yeni LoadGroupDetails çağrısı yapma - sürekli rebuild'i önle)
      final currentState = state;
      if (currentState is GroupDetailsLoaded) {
        // Mevcut state'i güncelle - yeni state emit et
        emit(GroupDetailsLoaded(
          group: currentState.group,
          safetyHistory: currentState.safetyHistory,
          qrCode: currentState.qrCode,
          pendingInvites: invites, // Güncel davetler
          memberLocations: currentState.memberLocations,
        ));
      } else {
        // State yoksa grup detaylarını yükle
        add(LoadGroupDetails(event.groupId));
      }
    } catch (e) {
      // Hata durumunda sessizce geç (sürekli error state'i önle)
      if (kDebugMode) {
        print('⚠️ LoadPendingInvites hatası: $e');
      }
    }
  }

  Future<void> _onApproveInvite(
    ApproveInvite event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _repository.approveInviteRequest(
        requestId: event.requestId,
        adminId: event.adminId,
      );
      if (success) {
        emit(GroupSuccess('Davet onaylandı'));
        // Grup detaylarını yeniden yükle
        // Event'ten groupId al (event'e eklenmeli)
        if (event.groupId != null) {
          add(LoadGroupDetails(event.groupId!));
        }
      } else {
        emit(GroupError('Davet onaylanamadı'));
      }
    } catch (e) {
      emit(GroupError('Davet onaylanamadı: $e'));
    }
  }

  Future<void> _onRejectInvite(
    RejectInvite event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _repository.rejectInviteRequest(
        requestId: event.requestId,
        adminId: event.adminId,
        reason: event.reason,
      );
      if (success) {
        emit(GroupSuccess('Davet reddedildi'));
        // Grup detaylarını yeniden yükle (requestId'den groupId çıkar)
        // Not: requestId formatı: 'invite_timestamp_random'
        // GroupId'yi başka bir şekilde bulmalıyız veya event'e eklemeliyiz
        // Şimdilik sadece success mesajı göster
      } else {
        emit(GroupError('Davet reddedilemedi'));
      }
    } catch (e) {
      emit(GroupError('Davet reddedilemedi: $e'));
    }
  }

  Future<void> _onReportSafetyStatus(
    ReportSafetyStatus event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _safetyService.reportSafetyStatus(
        groupId: event.groupId,
        memberId: event.memberId,
        memberName: event.memberName,
        status: event.status,
        earthquakeId: event.earthquakeId,
        notifyGroup: true,
      );
      if (success) {
        emit(GroupSuccess('Durum bildirildi'));
        // Güvenlik durumu geçmişini yeniden yükle
        add(LoadSafetyStatusHistory(groupId: event.groupId));
      } else {
        emit(GroupError('Durum bildirilemedi'));
      }
    } catch (e) {
      emit(GroupError('Durum bildirilemedi: $e'));
    }
  }

  Future<void> _onLoadSafetyStatusHistory(
    LoadSafetyStatusHistory event,
    Emitter<GroupState> emit,
  ) async {
    try {
      await _safetyService.getSafetyStatusHistory(
        groupId: event.groupId,
        days: event.days,
      );
      // State'i güncelle (GroupDetailsLoaded içinde)
      add(LoadGroupDetails(event.groupId));
    } catch (e) {
      emit(GroupError('Güvenlik durumu geçmişi yüklenemedi: $e'));
    }
  }

  Future<void> _onSetGroupLocation(
    SetGroupLocation event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _locationService.setGroupLocation(
        groupId: event.groupId,
        memberId: event.memberId,
        locationId: event.locationId,
      );
      if (success) {
        emit(GroupSuccess('Konum seçildi'));
        add(LoadGroupDetails(event.groupId));
      } else {
        emit(GroupError('Konum seçilemedi'));
      }
    } catch (e) {
      emit(GroupError('Konum seçilemedi: $e'));
    }
  }

  Future<void> _onLoadGroupLocation(
    LoadGroupLocation event,
    Emitter<GroupState> emit,
  ) async {
    try {
      await _locationService.getGroupLocation(
        groupId: event.groupId,
        memberId: event.memberId,
      );
      // State'i güncelle (GroupDetailsLoaded içinde)
      add(LoadGroupDetails(event.groupId));
    } catch (e) {
      emit(GroupError('Konum yüklenemedi: $e'));
    }
  }

  Future<void> _onDeleteGroup(
    DeleteGroup event,
    Emitter<GroupState> emit,
  ) async {
    emit(GroupLoading());
    try {
      final success = await _repository.deleteGroup(event.groupId, event.adminId);
      if (success) {
        emit(GroupSuccess('Grup silindi'));
        // Grupları yeniden yükle
        add(LoadUserGroups(event.adminId));
      } else {
        emit(GroupError('Grup silinemedi - Yetkiniz yok veya grup bulunamadı'));
      }
    } catch (e) {
      emit(GroupError('Grup silinemedi: $e'));
    }
  }
}
