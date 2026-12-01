import 'package:flutter_test/flutter_test.dart';
import 'package:global_solar_client_app/models/estimate.dart';
import 'package:global_solar_client_app/services/quotation_html.dart';

/// Client's formula:
///   40 kW x Rs.30,000/kW = Rs.12,00,000
///   + GST @ 8.9%         = Rs. 1,06,800
///   Final                = Rs.13,06,800
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  EstimateRecord commercial({
    required double kw,
    required int perKw,
    double gst = 8.9,
    bool gstIncluded = true,
    int structure = 0,
    int geda = 0,
    int meter = 0,
    int stamp = 0,
  }) {
    final e = EstimateModel(
      clientType: 'business',
      companyName: 'TEST INDUSTRIES',
      leadName: 'Test',
      mobileNumber: '9876543210',
      estimateNumber: 'EST-GST-1',
      capacityKw: kw,
      panelCount: 60,
      panelWatt: '610',
      panelBrand: 'Waaree',
      commercialPricePerKw: perKw,
      commercialGstPercent: gst,
      gstIncluded: gstIncluded,
      structureCostOverride: structure,
      gedaChargeOverride: geda,
      meterChargeOverride: meter,
      stampChargeOverride: stamp,
    );
    return EstimateRecord(
      id: 'gst-1',
      data: e,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );
  }

  test('40 kW @ 30,000 + 8.9% GST = 13,06,800', () async {
    final master = await MasterData.load();
    final html = await QuotationHtml.build(
      record: commercial(kw: 40, perKw: 30000),
      master: master,
    );

    expect(html.contains('12,00,000'), isTrue,
        reason: 'base 40 x 30,000 must appear');
    expect(html.contains('1,06,800'), isTrue,
        reason: 'GST 8.9% must appear');
    expect(html.contains('13,06,800'), isTrue,
        reason: 'final total must be base + GST');
    // GST shown as its own row
    expect(html.contains('GST @ 8.9%'), isTrue);
  });

  test('editable GST rate is respected (18%)', () async {
    final master = await MasterData.load();
    final html = await QuotationHtml.build(
      record: commercial(kw: 10, perKw: 20000, gst: 18),
      master: master,
    );
    // 10 x 20,000 = 2,00,000 ; GST 18% = 36,000 ; total 2,36,000
    expect(html.contains('2,00,000'), isTrue);
    expect(html.contains('36,000'), isTrue);
    expect(html.contains('2,36,000'), isTrue);
    expect(html.contains('GST @ 18%'), isTrue);
  });

  test('GST off -> total equals base', () async {
    final master = await MasterData.load();
    final html = await QuotationHtml.build(
      record: commercial(kw: 10, perKw: 20000, gstIncluded: false),
      master: master,
    );
    expect(html.contains('2,00,000'), isTrue);
    expect(html.contains('GST @ 8.9%'), isFalse,
        reason: 'no GST row when GST is turned off');
  });

  test('structure/GEDA/meter/stamp stay untaxed extras', () async {
    final master = await MasterData.load();
    final html = await QuotationHtml.build(
      record: commercial(
        kw: 40, perKw: 30000,
        structure: 50000, geda: 15340, meter: 81600, stamp: 300,
      ),
      master: master,
    );
    // GST must still be only 1,06,800 (on 12,00,000), not on the extras.
    expect(html.contains('1,06,800'), isTrue);
    // final = 12,00,000 + 1,06,800 + 1,47,240 extras = 14,54,040
    expect(html.contains('14,54,040'), isTrue);
  });
}
