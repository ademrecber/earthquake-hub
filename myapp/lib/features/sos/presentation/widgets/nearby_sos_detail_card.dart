import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/sos_call_entity.dart';
import 'package:geolocator/geolocator.dart';

/// Yakındaki SOS çağrısı detaylı kart widget'ı
class NearbySosDetailCard extends StatelessWidget {
  final SosCallEntity sosCall;
  final double? userLatitude;
  final double? userLongitude;
  final VoidCallback? onHelpOffer;

  const NearbySosDetailCard({
    super.key,
    required this.sosCall,
    this.userLatitude,
    this.userLongitude,
    this.onHelpOffer,
  });

  @override
  Widget build(BuildContext context) {
    final distance = _calculateDistance();
    final timeAgo = _formatTimeAgo(sosCall.createdAt);
    final helpCount = sosCall.helpAcceptedBy.length;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _showFullDetails(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık ve Durum
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _getStatusColor(sosCall.status).withValues(alpha: 0.2),
                    radius: 24,
                    child: Icon(
                      Icons.emergency,
                      color: _getStatusColor(sosCall.status),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sosCall.userName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor(sosCall.status).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                sosCall.status.displayName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _getStatusColor(sosCall.status),
                                ),
                              ),
                            ),
                            if (distance != null) ...[
                              const SizedBox(width: 8),
                              Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(
                                '${distance.toStringAsFixed(1)} km',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              // İletişim Bilgileri
              _buildInfoRow(
                icon: Icons.phone,
                label: 'Telefon',
                value: sosCall.phone,
                onTap: () => _makePhoneCall(sosCall.phone),
              ),
              const SizedBox(height: 8),
              // Konum
              _buildInfoRow(
                icon: Icons.location_on,
                label: 'Konum',
                value: '${sosCall.location.latitude.toStringAsFixed(6)}, ${sosCall.location.longitude.toStringAsFixed(6)}',
                onTap: () => _openMap(sosCall.location.latitude, sosCall.location.longitude),
              ),
              // Mesaj
              if (sosCall.message != null && sosCall.message!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildInfoRow(
                  icon: Icons.message,
                  label: 'Mesaj',
                  value: sosCall.message!,
                  maxLines: 2,
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              // Alt Bilgiler
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.access_time,
                      label: 'Paylaşım',
                      value: timeAgo,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.people,
                      label: 'Yardım Eden',
                      value: '$helpCount kişi',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Yardım Teklif Et Butonu
              if (onHelpOffer != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onHelpOffer,
                    icon: const Icon(Icons.handshake),
                    label: const Text('Yardım Teklif Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
    int maxLines = 1,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey[400]),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  double? _calculateDistance() {
    if (userLatitude == null || userLongitude == null) return null;
    return Geolocator.distanceBetween(
      userLatitude!,
      userLongitude!,
      sosCall.location.latitude,
      sosCall.location.longitude,
    ) / 1000; // km cinsinden
  }

  String _formatTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Az önce';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} dk önce';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} sa önce';
    } else {
      return '${difference.inDays} gün önce';
    }
  }

  Color _getStatusColor(SosStatus status) {
    switch (status) {
      case SosStatus.active:
        return Colors.red;
      case SosStatus.helpComing:
        return Colors.orange;
      case SosStatus.completed:
        return Colors.green;
      case SosStatus.cancelled:
        return Colors.grey;
    }
  }

  void _makePhoneCall(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _openMap(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showFullDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildFullDetailsSheet(context),
    );
  }

  Widget _buildFullDetailsSheet(BuildContext context) {
    final distance = _calculateDistance();
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getStatusColor(sosCall.status).withValues(alpha: 0.2),
                  radius: 30,
                  child: Icon(
                    Icons.emergency,
                    color: _getStatusColor(sosCall.status),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sosCall.userName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sosCall.status.displayName,
                        style: TextStyle(
                          fontSize: 14,
                          color: _getStatusColor(sosCall.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                controller: scrollController,
                children: [
                  _buildDetailSection(
                    'İletişim',
                    [
                      _buildDetailItem('Telefon', sosCall.phone, Icons.phone,
                          () => _makePhoneCall(sosCall.phone)),
                    ],
                  ),
                  _buildDetailSection(
                    'Konum',
                    [
                      _buildDetailItem(
                        'Koordinatlar',
                        '${sosCall.location.latitude.toStringAsFixed(6)}, ${sosCall.location.longitude.toStringAsFixed(6)}',
                        Icons.location_on,
                        () => _openMap(sosCall.location.latitude, sosCall.location.longitude),
                      ),
                      if (distance != null)
                        _buildDetailItem('Uzaklık', '${distance.toStringAsFixed(2)} km', Icons.straighten),
                    ],
                  ),
                  if (sosCall.message != null && sosCall.message!.isNotEmpty)
                    _buildDetailSection(
                      'Mesaj',
                      [
                        _buildDetailItem('Açıklama', sosCall.message!, Icons.message),
                      ],
                    ),
                  _buildDetailSection(
                    'Durum',
                    [
                      _buildDetailItem('Paylaşım Zamanı', _formatTimeAgo(sosCall.createdAt), Icons.access_time),
                      _buildDetailItem('Yardım Eden', '${sosCall.helpAcceptedBy.length} kişi', Icons.people),
                      _buildDetailItem('Onaylanan', '${sosCall.helpConfirmedBy.length} kişi', Icons.check_circle),
                    ],
                  ),
                ],
              ),
            ),
            if (onHelpOffer != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    onHelpOffer?.call();
                  },
                  icon: const Icon(Icons.handshake),
                  label: const Text('Yardım Teklif Et'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon, [VoidCallback? onTap]) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}

