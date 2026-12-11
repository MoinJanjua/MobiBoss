import UIKit
import FirebaseFirestore
import FirebaseAuth
import NVActivityIndicatorView

class AddRepairJobViewController: UIViewController {
    
    // MARK: - Outlets
    @IBOutlet weak var customerNameTf: UITextField!
    @IBOutlet weak var deviceNameTf: UITextField!
    @IBOutlet weak var EmployeeDropDown: DropDown!
    @IBOutlet weak var ProductNameTF: UITextField!
    @IBOutlet weak var partPriceTf: UITextField!
    @IBOutlet weak var shopNameDD: DropDown!
    @IBOutlet weak var paidUnpaidStatus: DropDown!
    @IBOutlet weak var amountPaidTF: UITextField!
    @IBOutlet weak var EmployeshareTypeTF: UITextField!
    @IBOutlet weak var EmployeeShareAmountTf: UITextField!
    @IBOutlet weak var datePicker: UIDatePicker!
    @IBOutlet weak var submitBtn: UIButton!
    
    @IBOutlet weak var totalProfit: UILabel!
    @IBOutlet weak var totalProductPrice: UILabel!
    // Status Buttons
    @IBOutlet weak var labourCostpaidBtn: UIButton!
    @IBOutlet weak var labourCostunpaidBtn: UIButton!
    @IBOutlet weak var labourCostdeliverpaidBtn: UIButton!
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    @IBOutlet weak var productsTableView: UITableView!
    @IBOutlet weak var tVHeightConst: NSLayoutConstraint!
    
    @IBOutlet weak var produclb: UILabel!
    @IBOutlet weak var pricrlb: UILabel!
    @IBOutlet weak var shoplb: UILabel!
    @IBOutlet weak var titlepaidsatuslb: UILabel!
    
    var localProducts: [LocalProduct] = []
    var editingProductIndex: Int? = nil
    
    // MARK: - Variables
    var isManualEntry = false
    var labourPaymentStatus = "unpaid"
    var productPaymentStatus = "unpaid"
    let db = Firestore.firestore()
    var jobToEdit: RepairJob?
    // Called after a job is successfully created/updated so the list can refresh.
    var onDataChanged: (() -> Void)?
    var employeesList: [Employee] = []
    var availableParts: [Part] = []
    var selectedTechnicianId: String = ""
    // Prevents a double tap / slow network from saving the job twice
    // (which used to create duplicate earning rows in Employee History).
    private var isSavingJob = false
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUIInitialState()
        self.paidUnpaidStatus.optionArray = ["Paid","Unpaid","Delivered"]
        
        self.paidUnpaidStatus.didSelect { (name, index, _) in
            self.paidUnpaidStatus.text = name
        }
        setupTableView()
    }
    
    
    private func setupTableView() {
            productsTableView.delegate = self
            productsTableView.dataSource = self
        }
    
    private func setupUIInitialState() {
        [partPriceTf, amountPaidTF, EmployeeShareAmountTf].forEach {
            $0?.keyboardType = .decimalPad
            $0?.delegate = self
            $0?.addTarget(self, action: #selector(calculateRealTimeProfit), for: .editingChanged)
        }
    }
    
    private func fetchInitialData() {
        fetchEmployees {
            self.fetchShops()
            if let job = self.jobToEdit {
                self.setupEditMode(with: job)
            }
        }
    }
    
    @objc private func calculateRealTimeProfit() {
        let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            let customerPaid = Double(amountPaidTF.text ?? "0") ?? 0.0
            
            let profit = customerPaid - totalPartsCost
            
            // Update the label
            totalProfit.text = "Total Profit: PKR \(profit)"
            
        }
    
    override func viewWillAppear(_ animated: Bool) {
    
        updateProductsHeight()
        fetchInitialData()
        
    }
    
    func hidetititleLb(isHidden:Bool)
    {
        produclb.isHidden = isHidden
        pricrlb.isHidden = isHidden
        shoplb.isHidden = isHidden
        titlepaidsatuslb.isHidden = isHidden
    }
    
    func updateProductsHeight()
    {
        if localProducts.count == 0
        {
            tVHeightConst.constant = 270
            hidetititleLb(isHidden: true)
        }
        else if localProducts.count == 1
        {
            tVHeightConst.constant = 350
            hidetititleLb(isHidden: false)
        }
        else if localProducts.count == 2
        {
            tVHeightConst.constant = 410
            hidetititleLb(isHidden: false)
        }
        
        else if localProducts.count >= 3
        {
            tVHeightConst.constant = 470
            hidetititleLb(isHidden: false)
        }
    }
    
    
    // MARK: - Data Fetching
    func fetchEmployees(completion: @escaping () -> Void) {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        self.activityIndicator.startAnimating()
        db.collection("Employees").whereField("owner_id", isEqualTo: ownerID).getDocuments { (snapshot, error) in
            if let docs = snapshot?.documents {
                self.employeesList = docs.compactMap { doc -> Employee? in
                    let data = doc.data()
                    // Added missing contact and joinDate parameters
                    return Employee(id: doc.documentID,
                                    name: data["name"] as? String ?? "",
                                    category: data["category"] as? String ?? "",
                                    shareValue: data["share_value"] as? String ?? "",
                                    contact: data["contact"] as? String ?? "",
                                    joinDate: (data["join_date"] as? Timestamp)?.dateValue() ?? Date())
                }
                
                var names = ["Owner"]
                names.append(contentsOf: self.employeesList.map { $0.name })
                self.EmployeeDropDown.optionArray = names
                
                self.EmployeeDropDown.didSelect { (name, index, _) in
                    if name == "Owner" {
                        self.selectedTechnicianId = "OWNER"
                        self.EmployeshareTypeTF.text = "Fixed"
                        self.EmployeeShareAmountTf.text = "0"
                    } else {
                        let emp = self.employeesList[index - 1]
                        self.selectedTechnicianId = emp.id
                        self.EmployeshareTypeTF.text = emp.category // This will now be "Fixed Monthly Salary"
                        self.EmployeeShareAmountTf.text = emp.shareValue
                    }
                }
            }
            self.activityIndicator.stopAnimating()
            completion()
        }
    }
    
    
    func fetchShops()
    {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: userId)
            .getDocuments { (snapshot, error) in
                if let docs = snapshot?.documents {
                    let shopNames = docs.compactMap { $0.data()["shopName"] as? String }
                    self.shopNameDD.optionArray = shopNames
                }
            }
        
        self.shopNameDD.didSelect { (name, index, _) in
            self.shopNameDD.text = name
        }
    }
    
    
    
    // MARK: - Missing Helper Functions
    func resetLabourButtons() {
        labourCostpaidBtn.backgroundColor = .black
        labourCostunpaidBtn.backgroundColor = .black
        labourCostdeliverpaidBtn.backgroundColor = .black
    }
    
    // MARK: - Core Calculations & Saving
        @IBAction func saveJobTapped(_ sender: Any) {
            guard let ownerID = Auth.auth().currentUser?.uid,
                  let technician = EmployeeDropDown.text, !technician.isEmpty else {
                return
            }
            guard !isSavingJob else { return }
            isSavingJob = true
            (sender as? UIButton)?.isEnabled = false

            self.activityIndicator.startAnimating()
            
            // 1. Inputs & Logic
            let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            //let part_buyingCost = Double(partPriceTf.text ?? "0") ?? 0.0
            let amountpaid = Double(amountPaidTF.text ?? "0") ?? 0.0
            let shareValueInput = Double(EmployeeShareAmountTf.text ?? "0") ?? 0.0
            
            // Total Profit = Customer Paid - Part Cost
            let total_Profit = amountpaid - totalPartsCost
            
            var employeeEarnings = 0.0
            if technician != "Owner" && EmployeshareTypeTF.text != "Fixed Monthly Salary" {
                
                if EmployeshareTypeTF.text == "Percentage (Profit Share)" {
                    employeeEarnings = (total_Profit * shareValueInput) / 100.0
                } else if EmployeshareTypeTF.text == "Job Based (Fixed)" {
                    // Only give earnings if it is a per-job fixed rate
                    employeeEarnings = shareValueInput
                }
            } else {
                // If Monthly Salary or Owner, earnings for this specific job is 0
                employeeEarnings = 0.0
            }
            var allPartsUsed = localProducts.map { $0.productName }.joined(separator: ", ")
            let ownerLabourShare = total_Profit - employeeEarnings
            let selectedShopName = shopNameDD.text ?? "General"
            
            if allPartsUsed.isEmpty {
                allPartsUsed = ProductNameTF.text ?? ""
            }
            
            // 2. Prepare Data for RepairJobs
            let jobData: [String: Any] = [
                "customerName": customerNameTf.text ?? "",
                "deviceModel": deviceNameTf.text ?? "",
                "technicianName": technician,
                "technicianId": selectedTechnicianId,
                "partUsed":  allPartsUsed,
                "partsCost": totalPartsCost,
                "totalBill": amountpaid,
                "labourCost": total_Profit,
                "employeeProfit": employeeEarnings,
                "totalProfitCost": ownerLabourShare,
                "labourPaymentStatus": labourPaymentStatus,
                "productPaymentStatus": productPaymentStatus,
                "shareType": EmployeshareTypeTF.text ?? "Fixed",
                "originalShareValue": shareValueInput,
                "date": Timestamp(date: datePicker.date),
                "owner_id": ownerID,
                "shopName": selectedShopName
            ]
            
            // 3. Save to RepairJobs
            if let jobID = jobToEdit?.id {
                let originalShopName = jobToEdit?.shopName ?? "" // Keep track of the old shop
                
                db.collection("RepairJobs").document(jobID).setData(jobData, merge: true)
                self.syncEmployeeEarningsRecord(jobID: jobID, technicianId: self.selectedTechnicianId, technicianName: technician, amount: employeeEarnings, date: self.datePicker.date, previousTechnicianId: jobToEdit?.technicianId)
                
                for product in localProducts {
                    if product.id == nil {
                        // New part added during edit
                        self.updateShopDetails(product: product, ownerID: ownerID, jobID: jobID)
                    } else {
                        // Existing part: Check for shop changes or status updates
                        self.updateExistingPart(product: product,
                                                originalShopName: product.originalShopName ?? product.shopName,
                                                ownerID: ownerID,
                                                jobID: jobID)
                    }
                }
            }
            else {
                // CREATING NEW JOB
                // 1. Create a reference first to get the ID
                let newJobRef = db.collection("RepairJobs").document()
                let newJobID = newJobRef.documentID // This is your generated jobID
                
                // 2. Save the job data
                newJobRef.setData(jobData) { error in
                    if let error = error {
                        print("Error saving job: \(error.localizedDescription)")
                    } else {
                        // 3. Save the parts using the newJobID
                        self.syncEmployeeEarningsRecord(jobID: newJobID, technicianId: self.selectedTechnicianId, technicianName: technician, amount: employeeEarnings, date: self.datePicker.date)
                        for product in self.localProducts {
                            self.updateShopDetails(product: product,
                                                       ownerID: ownerID,
                                                       jobID: newJobID)
                        }
                    }
                    self.localProducts.removeAll()
                    UserDefaults.standard.removeObject(forKey: "pending_products")
                }
            }
            
           
            DispatchQueue.main.asyncAfter(deadline: .now() + 1)
            {
                self.activityIndicator.stopAnimating()
                // Tell the list a record was created/updated so it refreshes.
                self.onDataChanged?()
                self.dismiss(animated: true)
            }
        }
        
        // This adds a purchase record directly into your ShopDetails collection
    private func updateShopDetails(product: LocalProduct, ownerID: String, jobID: String) {
        let db = Firestore.firestore()
        // Capture on the main thread; used inside the async callback below.
        let deviceModel = deviceNameTf.text ?? ""

        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("shopName", isEqualTo: product.shopName)
            .getDocuments { (snapshot, error) in
                
                if let error = error { return }
                guard let shopDoc = snapshot?.documents.first else { return }
                
                let shopRef = shopDoc.reference
                
                let lineItem: [String: Any] = [
                    "itemName": product.productName,
                    "itemCost": product.partPrice,
                    "repairJobID": jobID,
                    "shopName": product.shopName,
                    "deviceModel": deviceModel,
                    "status": product.status, // <--- Using individual status
                    "type": "Repair Purchase",
                    "date": Timestamp(date: Date()),
                    "owner_id": ownerID
                ]
                
                shopRef.collection("Purchases").addDocument(data: lineItem)
            }
    }
    
    
    private func updateExistingPart(product: LocalProduct, originalShopName: String, ownerID: String, jobID: String) {
        // Capture on the main thread; used inside the async callbacks below.
        let deviceModel = deviceNameTf.text ?? ""

        // 1. If the shop name hasn't changed, just update the status/price
        if product.shopName == originalShopName {
            db.collection("ShopDetails").whereField("owner_id", isEqualTo: ownerID)
                .whereField("shopName", isEqualTo: product.shopName).getDocuments { snapshot, _ in
                    guard let shopDoc = snapshot?.documents.first else { return }
                    if let partID = product.id {
                        shopDoc.reference.collection("Purchases").document(partID).updateData([
                            "status": product.status,
                            "itemName": product.productName,
                            "itemCost": product.partPrice,
                            "deviceModel": deviceModel
                        ])
                    }
                }
        } else {
            deletePartFromFirestore(partID: product.id ?? "", shopName: originalShopName, ownerID: ownerID)

               // Create in new shop and capture the new ID
               db.collection("ShopDetails")
                   .whereField("owner_id", isEqualTo: ownerID)
                   .whereField("shopName", isEqualTo: product.shopName)
                   .getDocuments { [weak self] snapshot, _ in
                       guard let self = self, let shopDoc = snapshot?.documents.first else { return }

                       let lineItem: [String: Any] = [
                           "itemName": product.productName,
                           "itemCost": product.partPrice,
                           "repairJobID": jobID,
                           "shopName": product.shopName,
                           "deviceModel": deviceModel,
                           "status": product.status,
                           "type": "Repair Purchase",
                           "date": Timestamp(date: Date()),
                           "owner_id": ownerID
                       ]

                       var ref: DocumentReference? = nil
                       ref = shopDoc.reference.collection("Purchases").addDocument(data: lineItem) { _ in
                           // Sync the new ID + originalShopName back into localProducts
                           if let newID = ref?.documentID,
                              let idx = self.localProducts.firstIndex(where: { $0.id == product.id }) {
                               self.localProducts[idx] = LocalProduct(
                                   id: newID,
                                   productName: product.productName,
                                   partPrice: product.partPrice,
                                   shopName: product.shopName,
                                   status: product.status,
                                   originalShopName: product.shopName   // reset baseline
                               )
                           }
                       }
                   }
        }
    }
    private func fetchPurchasedParts(for jobID: String) {
        print("DEBUG: Starting fetch for JobID: \(jobID)") // Check if this prints
        guard let ownerID = Auth.auth().currentUser?.uid else { return }
        
        self.activityIndicator.startAnimating()
        
        db.collectionGroup("Purchases")
            .whereField("repairJobID", isEqualTo: jobID)
            .getDocuments { (snapshot, error) in
                
                DispatchQueue.main.async {
                    self.activityIndicator.stopAnimating()
                    
                    if let error = error {
                        print("DEBUG: Firestore Error: \(error.localizedDescription)")
                        return
                    }
                    
                    let count = snapshot?.documents.count ?? 0
                    print("DEBUG: Documents found: \(count)") // If this is 0, the query criteria didn't match anything
                    
                    if count == 0 {
                        // Try a secondary check: Are there any purchases at all?
                        print("DEBUG: No parts found for this jobID. Check if 'repairJobID' exists in Firestore.")
                    }

                    self.localProducts = snapshot?.documents.compactMap { doc -> LocalProduct? in
                        let data = doc.data()
                        let shop = data["shopName"] as? String ?? ""
                        return LocalProduct(
                            id: doc.documentID,
                            productName: data["itemName"] as? String ?? "",
                            partPrice: data["itemCost"] as? Double ?? 0.0,
                            shopName: shop,
                            status: data["status"] as? String ?? "",
                            originalShopName: shop // ← SET IT HERE (same value on load)
                        )
                    } ?? []
                    self.productsTableView.reloadData()
                    self.updateProductsHeight()
                    self.updateTotalCosts()
                }
            }
    }
    
    
    
    // MARK: - Edit Mode
    func setupEditMode(with job: RepairJob)
    {
        customerNameTf.text = job.customerName
        deviceNameTf.text = job.deviceName
        EmployeeDropDown.text = job.repairedBy
        selectedTechnicianId = job.technicianId
        
        // 1. Clear array and fetch the REAL data from the Purchases collection
        self.localProducts.removeAll()
        self.productsTableView.reloadData() // Clear UI immediately
        
        if !job.id.isEmpty {
            fetchPurchasedParts(for: job.id)
        }

        // 2. Set the rest of the UI
        amountPaidTF.text = "\(job.totalBill)"
        EmployeshareTypeTF.text = job.shareType
        EmployeeShareAmountTf.text = "\(job.originalShareValue)"
        shopNameDD.text = job.shopName
        
        let initialProfit = job.totalBill - job.partsCost
        totalProfit.text = "Total Profit: PKR \(initialProfit)"
        totalProductPrice.text = "PKR \(job.partsCost)"
        
        updateStatusButtons(labour: job.labourPaymentStatus, product: job.productPaymentStatus)
        submitBtn.setTitle("Update Job", for: .normal)
    }
    
    private func updateStatusButtons(labour: String, product: String) {
        labourPaymentStatus = labour
        productPaymentStatus = product
        resetLabourButtons()
        
        if labour == "paid" { labourCostpaidBtn.backgroundColor = .systemGreen }
        else if labour == "unpaid" { labourCostunpaidBtn.backgroundColor = .systemGreen }
        else { labourCostdeliverpaidBtn.backgroundColor = .systemGreen }
     
    }
    
    
    // MARK: - Status Actions
    @IBAction func labourStatusTapped(_ sender: UIButton) {
        resetLabourButtons()
        sender.backgroundColor = .systemGreen
        
        if sender == labourCostpaidBtn { labourPaymentStatus = "paid" }
        else if sender == labourCostunpaidBtn { labourPaymentStatus = "unpaid" }
        else { labourPaymentStatus = "deliverpaid" }
    }
  

    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
    

}


extension AddRepairJobViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        // Allow the backspace
        if string.isEmpty { return true }
        
        // Check if the specific text fields are being edited
        if textField == partPriceTf || textField == amountPaidTF  {
            
            // Allow only numbers and a single decimal point
            let allowedCharacters = CharacterSet(charactersIn: "0123456789.")
            let characterSet = CharacterSet(charactersIn: string)
            
            // Check if user is trying to add a second decimal point
            if string == "." && (textField.text?.contains(".") ?? false) {
                return false
            }
            
            return allowedCharacters.isSuperset(of: characterSet)
        }
        return true
    }
}


 // MARK: UItabelView Details
extension AddRepairJobViewController:UITableViewDelegate, UITableViewDataSource {
    private func saveToUserDefaults() {
            if let encoded = try? JSONEncoder().encode(localProducts) {
                UserDefaults.standard.set(encoded, forKey: "pending_products")
            }
        }

        private func loadLocalProducts() {
            if let data = UserDefaults.standard.data(forKey: "pending_products"),
               let decoded = try? JSONDecoder().decode([LocalProduct].self, from: data) {
                localProducts = decoded
                productsTableView.reloadData()
                updateTotalCosts()
            }
        }

    @IBAction func AddproductTapped(_ sender: Any) {
        guard let name = ProductNameTF.text, !name.isEmpty,
              let priceText = partPriceTf.text, let price = Double(priceText),
              let shop = shopNameDD.text, !shop.isEmpty,
              let status = paidUnpaidStatus.text, !status.isEmpty else {
            showAlert(title: "Error!", message: "Please fill all product fields including Payment Status")
            return
        }
        
        if let index = editingProductIndex {
            // --- UPDATING AN EXISTING SELECTION ---
            let existing = localProducts[index]
            let preservedOriginalShop = existing.originalShopName ?? existing.shopName  // keep the ORIGINAL shop

            localProducts[index] = LocalProduct(
                id: existing.id,
                productName: name,
                partPrice: price,
                shopName: shop,
                status: status,
                originalShopName: preservedOriginalShop   // ← KEY FIX
            )
            editingProductIndex = nil
        } else {
            // --- ADDING NEW ---
            if let existingIndex = localProducts.firstIndex(where: { $0.productName == name && $0.shopName == shop }) {
                let existing = localProducts[existingIndex]
                let preservedOriginalShop = existing.originalShopName ?? existing.shopName

                localProducts[existingIndex] = LocalProduct(
                    id: existing.id,
                    productName: name,
                    partPrice: price,
                    shopName: shop,
                    status: status,
                    originalShopName: preservedOriginalShop   // ← KEY FIX
                )
            } else {
                let newProduct = LocalProduct(productName: name, partPrice: price, shopName: shop, status: status)
                localProducts.append(newProduct)
            }
        }

        saveToUserDefaults()
        productsTableView.reloadData()
        updateTotalCosts()
        updateProductsHeight()
        let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
        totalProductPrice.text = "PKR \(totalPartsCost)"
        // Clear fields
        ProductNameTF.text = ""
        partPriceTf.text = ""
        // Reset button title back to default
        self.submitBtn.setTitle("Add Product", for: .normal)
    }
        
        // Helper to sum up all local parts to update the profit label
        private func updateTotalCosts() {
            let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            let amountPaid = Double(amountPaidTF.text ?? "0") ?? 0.0
            totalProfit.text = "Total Profit: PKR \(amountPaid - totalPartsCost)"
            totalProductPrice.text = "PKR \(totalPartsCost)"
        }
    
    
    
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
            return localProducts.count
        }
        
        func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
            let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! LocalProductsTableViewCell
            let item = localProducts[indexPath.row]
            cell.ProductNamelb?.text = item.productName
            cell.shopNamelb?.text =  item.shopName
            cell.partPricelb.text = "PKR \n\(item.partPrice)"
            cell.statuslb.text = item.status
            return cell
        }
        
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let productToDelete = localProducts[indexPath.row]
            
            // If it has an ID, it's in Firebase. Delete it there too.
            if let firestoreID = productToDelete.id, let ownerID = Auth.auth().currentUser?.uid {
                deletePartFromFirestore(partID: firestoreID, shopName: productToDelete.shopName, ownerID: ownerID)
            }
            
            localProducts.remove(at: indexPath.row)
            saveToUserDefaults()
            tableView.deleteRows(at: [indexPath], with: .fade)
            updateTotalCosts()
            updateProductsHeight()
        }
    }
    
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        
        // Edit Action
        let editAction = UIContextualAction(style: .normal, title: "Edit") { [weak self] (action, view, completionHandler) in
            guard let self = self else { return }
            
            let product = self.localProducts[indexPath.row]
            
            // 1. Fill the text fields with existing data
            self.ProductNameTF.text = product.productName
            self.partPriceTf.text = "\(product.partPrice)"
            self.shopNameDD.text = product.shopName
            self.paidUnpaidStatus.text = product.status
            
            // 2. Set the tracking index and change button title
            self.editingProductIndex = indexPath.row
            self.submitBtn.setTitle("Update Product", for: .normal) // Change visual cue
            
            // Scroll to top or focus on text field so user knows they are editing
            self.ProductNameTF.becomeFirstResponder()
            
            completionHandler(true)
        }
        editAction.backgroundColor = .systemBlue
        
        // Delete Action (keep your existing logic)
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] (action, view, completionHandler) in
            self?.tableView(tableView, commit: .delete, forRowAt: indexPath)
            completionHandler(true)
        }
        
        return UISwipeActionsConfiguration(actions: [deleteAction, editAction])
    }
    
    private func deletePartFromFirestore(partID: String, shopName: String, ownerID: String) {
        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("shopName", isEqualTo: shopName)
            .getDocuments { snapshot, _ in
                guard let shopDoc = snapshot?.documents.first else { return }
                shopDoc.reference.collection("Purchases").document(partID).delete()
            }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        60
    }
}



//Employee Record update
extension AddRepairJobViewController
{
    
    private func syncEmployeeEarningsRecord(jobID: String, technicianId: String, technicianName: String, amount: Double, date: Date, isDeletion: Bool = false, previousTechnicianId: String? = nil) {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }

        // Only credit the employee once the labour cost has actually been paid.
        let shouldAddEarnings = technicianId != "OWNER"
            && EmployeshareTypeTF.text != "Fixed Monthly Salary"
            && labourPaymentStatus == "paid"
        let willAdd = !isDeletion && amount != 0 && shouldAddEarnings
        let deviceName = self.deviceNameTf.text ?? "Device"

        // Only the job's current technician and (on edit) its previous technician
        // may have their earning for this job replaced. Rows of any other employee
        // that happen to carry this jobID are left untouched.
        var affectedEmployees: Set<String> = [technicianId]
        if let prev = previousTechnicianId, !prev.isEmpty { affectedEmployees.insert(prev) }

        let earningsRef = db.collection("EmployeePayments")

        // 1. Remove the old record(s) for this job to avoid duplicates on update
        //    (also clears the earning if labour went back to unpaid or the technician changed)
        earningsRef.whereField("repairJobID", isEqualTo: jobID).getDocuments { (snapshot, error) in
            let oldDocs = (snapshot?.documents ?? []).filter {
                affectedEmployees.contains($0.data()["employeeId"] as? String ?? "")
            }

            // Old earning per employee, so we can tell the user what changed.
            var removedByEmployee: [String: (name: String, amount: Double)] = [:]
            for doc in oldDocs {
                let data = doc.data()
                let empId = data["employeeId"] as? String ?? ""
                let name = data["employeeName"] as? String ?? ""
                let amt = data["amountPaid"] as? Double ?? 0
                let prev = removedByEmployee[empId]?.amount ?? 0
                removedByEmployee[empId] = (name, prev + amt)
            }

            let group = DispatchGroup()
            oldDocs.forEach { doc in
                group.enter()
                doc.reference.delete { _ in group.leave() }
            }

            group.notify(queue: .main) {
                // 2. Leave a visible, zero-amount note in history whenever an earning
                //    was removed or its amount changed, so balance changes are traceable.
                for (empId, removed) in removedByEmployee {
                    let newAmountForEmp = (willAdd && empId == technicianId) ? -amount : 0
                    if abs(removed.amount - newAmountForEmp) < 0.009 { continue } // nothing changed
                    self.addEarningAdjustmentNote(ownerID: ownerID,
                                                  employeeId: empId,
                                                  employeeName: removed.name,
                                                  jobID: jobID,
                                                  deviceName: deviceName,
                                                  oldAmount: removed.amount,
                                                  newAmount: newAmountForEmp)
                }

                if !willAdd { return }

                // 3. Fetch ALL previous payments/earnings for this employee to calculate the running balance
                earningsRef.whereField("employeeId", isEqualTo: technicianId)
                    .whereField("owner_id", isEqualTo: ownerID)
                    .order(by: "date", descending: false) // Get them in chronological order
                    .getDocuments { (paySnapshot, _) in
                        
                        // Calculate the "Running Total" (Sum of all amountPaid)
                        // In your system: Positive = Advance Given, Negative = Earnings/Debt Reduction
                        let totalHistoryBalance = paySnapshot?.documents.compactMap {
                            $0.data()["amountPaid"] as? Double
                        }.reduce(0, +) ?? 0.0
                        
                        // The "Amount Owed" at this exact moment is the total history balance
                        let amountOwedBeforeThisJob = totalHistoryBalance
                        let newBalanceAfterThisJob = amountOwedBeforeThisJob - amount
                        
                        let newRecord: [String: Any] = [
                            "owner_id": ownerID,
                            "employeeId": technicianId,
                            "employeeName": technicianName,
                            "amountPaid": -amount, // The 'payment' is the work done (reduces what owner owes)
                            "repairJobID": jobID,
                            "note": "Earned from Job: \(deviceName)",
                            "date": Timestamp(date: date),
                            "type": "Earnings",
                            "totalOwedAtTime": amountOwedBeforeThisJob, // This is your "PKR 500" in the screenshot
                            "remainingBalance": newBalanceAfterThisJob // This is the final result
                        ]
                        
                        earningsRef.addDocument(data: newRecord)
                    }
            }
        }
    }

    /// Writes an information-only row (amountPaid = 0, so the balance is not affected)
    /// explaining that a job's earning was removed or changed by a job update.
    /// It deliberately has no `repairJobID`, so later job saves never delete it.
    private func addEarningAdjustmentNote(ownerID: String, employeeId: String, employeeName: String,
                                          jobID: String, deviceName: String,
                                          oldAmount: Double, newAmount: Double) {
        let fmt: (Double) -> String = { String(format: "%.0f", abs($0)) }
        // Negative amountPaid = earned, positive = charged to the employee (loss share).
        let describe: (Double) -> String = { $0 > 0 ? "charge PKR \(fmt($0))" : "earning PKR \(fmt($0))" }
        let note: String
        if abs(newAmount) < 0.009 {
            note = "Job updated (\(deviceName)): \(describe(oldAmount)) removed"
        } else {
            note = "Job updated (\(deviceName)): \(describe(oldAmount)) changed to \(describe(newAmount))"
        }

        let earningsRef = db.collection("EmployeePayments")
        earningsRef.whereField("employeeId", isEqualTo: employeeId).getDocuments { snapshot, _ in
            let balance = snapshot?.documents.compactMap { $0.data()["amountPaid"] as? Double }.reduce(0, +) ?? 0
            let record: [String: Any] = [
                "owner_id": ownerID,
                "employeeId": employeeId,
                "employeeName": employeeName,
                "amountPaid": 0.0,
                "adjustedJobID": jobID,
                "note": note,
                "date": Timestamp(date: Date()),
                "type": "Adjustment",
                "totalOwedAtTime": balance,
                "remainingBalance": balance
            ]
            earningsRef.addDocument(data: record)
        }
    }
}
