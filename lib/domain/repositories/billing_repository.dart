import '../entities/billing/bill_draft.dart';
import '../entities/billing/catalog_item.dart';
import '../entities/billing/customer_details.dart';
import '../entities/billing/invoice_model.dart';
import '../entities/billing/vehicle_details.dart';

abstract class BillingRepository {
  Future<List<CustomerDetails>> searchCustomers(String query);

  Future<List<CatalogItem>> getServicesCatalog();

  Future<List<CatalogItem>> getPartsCatalog();

  Future<List<String>> getVehicleBrands(VehicleCategory category);

  Future<List<String>> getVehicleModels(VehicleCategory category, String brand);

  Future<List<String>> getFuelTypes();

  Future<List<String>> getVehicleYears();

  Future<List<String>> getPartBrands();

  Future<InvoiceModel> submitInvoice(BillDraft draft);

  Future<List<InvoiceModel>> getInvoices({InvoiceStatus? status});
}

