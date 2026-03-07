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
    @IBOutlet weak var productcostpaidBtn: UIButton!
    @IBOutlet weak var productCostunpaidBtn: UIButton!
    
    @IBOutlet weak var activityIndicator: NVActivityIndicatorView!
    @IBOutlet weak var productsTableView: UITableView!
    @IBOutlet weak var tVHeightConst: NSLayoutConstraint!
    
    var localProducts: [LocalProduct] = []
    
    // MARK: - Variables
    var isManualEntry = false
    var labourPaymentStatus = "unpaid"
    var productPaymentStatus = "unpaid"
    let db = Firestore.firestore()
    var jobToEdit: RepairJob?
    var employeesList: [Employee] = []
    var availableParts: [Part] = []
    var selectedTechnicianId: String = ""
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUIInitialState()
       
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
    
    func updateProductsHeight()
    {
        if localProducts.count == 0
        {
            tVHeightConst.constant = 200
        }
        else if localProducts.count == 1
        {
            tVHeightConst.constant = 260
        }
        else if localProducts.count == 2
        {
            tVHeightConst.constant = 320
        }
        
        else if localProducts.count == 3
        {
            tVHeightConst.constant = 380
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
                        self.EmployeshareTypeTF.text = emp.category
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
    
    func resetProductButtons() {
        productcostpaidBtn.backgroundColor = .black
        productCostunpaidBtn.backgroundColor = .black
    }
    
    
    // MARK: - Core Calculations & Saving
    // MARK: - Core Calculations & Saving
        @IBAction func saveJobTapped(_ sender: Any) {
            guard let ownerID = Auth.auth().currentUser?.uid,
                  let technician = EmployeeDropDown.text, !technician.isEmpty else {
                return
            }
            
            self.activityIndicator.startAnimating()
            
            // 1. Inputs & Logic
            let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            //let part_buyingCost = Double(partPriceTf.text ?? "0") ?? 0.0
            let amountpaid = Double(amountPaidTF.text ?? "0") ?? 0.0
            let shareValueInput = Double(EmployeeShareAmountTf.text ?? "0") ?? 0.0
            
            // Total Profit = Customer Paid - Part Cost
            let total_Profit = amountpaid - totalPartsCost
            
            var employeeEarnings = 0.0
            if technician != "Owner" {
                if EmployeshareTypeTF.text == "Percentage (Profit Share)" {
                    employeeEarnings = (total_Profit * shareValueInput) / 100.0
                } else {
                    employeeEarnings = shareValueInput
                }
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
                // EDITING EXISTING JOB
                db.collection("RepairJobs").document(jobID).setData(jobData, merge: true)
                
                for product in localProducts {
                    if product.id == nil {
                        // This is a NEW part added during edit mode
                        updateShopDetails(shopName: product.shopName,
                                          itemName: product.productName,
                                          cost: product.partPrice,
                                          ownerID: ownerID,
                                          jobID: jobID)
                    } else {
                        // This part already exists.
                        // Optional: Update the status (paid/unpaid) if it changed
                        updateExistingPartStatus(partID: product.id!, shopName: product.shopName, ownerID: ownerID)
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
                        for product in self.localProducts {
                            self.updateShopDetails(shopName: product.shopName,
                                                   itemName: product.productName,
                                                   cost: product.partPrice,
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
                self.dismiss(animated: true)
            }
        }
        
        // This adds a purchase record directly into your ShopDetails collection
    private func updateShopDetails(shopName: String, itemName: String, cost: Double, ownerID: String,jobID: String) {
        let db = Firestore.firestore()
        
        // 1. Find the specific shop document first
        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("shopName", isEqualTo: shopName)
            .getDocuments { (snapshot, error) in
                
                if let error = error {
                    print("Error finding shop: \(error.localizedDescription)")
                    return
                }
                
                // 2. Check if the shop exists
                guard let shopDoc = snapshot?.documents.first else {
                    print("Shop not found in database. Please ensure the shop is created first.")
                    return
                }
                
                let shopRef = shopDoc.reference
                
                // 3. Prepare the Line Item data
                let lineItem: [String: Any] = [
                    "itemName": itemName,
                    "itemCost": cost,
                    "repairJobID": jobID,
                    "status": self.productPaymentStatus, // "paid" or "unpaid"
                    "type": "Repair Purchase",
                    "date": Timestamp(date: Date()),
                    "owner_id": ownerID
                ]
                
                // 4. Add the purchase as a line item in a SUBCOLLECTION
                shopRef.collection("Purchases").addDocument(data: lineItem) { error in
                    if let error = error {
                        print("Error adding line item: \(error.localizedDescription)")
                    } else {
                        print("Successfully added line item to \(shopName)")
                    }
                }
            }
    }
    
    
    private func updateExistingPartStatus(partID: String, shopName: String, ownerID: String) {
        // 1. Find the shop first
        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: ownerID)
            .whereField("shopName", isEqualTo: shopName)
            .getDocuments { (snapshot, error) in
                
                guard let shopDoc = snapshot?.documents.first else {
                    print("DEBUG: Could not find shop to update part status")
                    return
                }
                
                // 2. Update the specific purchase document
                let partRef = shopDoc.reference.collection("Purchases").document(partID)
                
                partRef.updateData([
                    "status": self.productPaymentStatus // Updates to match your UI selection
                ]) { error in
                    if let error = error {
                        print("DEBUG: Error updating part status: \(error.localizedDescription)")
                    } else {
                        print("DEBUG: Successfully updated status for part: \(partID)")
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
                        return LocalProduct(
                            id: doc.documentID, // <--- Capture the ID here!
                            productName: data["itemName"] as? String ?? "",
                            partPrice: data["itemCost"] as? Double ?? 0.0,
                            shopName: self.shopNameDD.text ?? ""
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
        //self.localProducts.removeAll()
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
        resetProductButtons()
        
        if labour == "paid" { labourCostpaidBtn.backgroundColor = .systemGreen }
        else if labour == "unpaid" { labourCostunpaidBtn.backgroundColor = .systemGreen }
        else { labourCostdeliverpaidBtn.backgroundColor = .systemGreen }
        
        if product == "paid" { productcostpaidBtn.backgroundColor = .systemGreen }
        else { productCostunpaidBtn.backgroundColor = .systemGreen }
    }
    
    
    // MARK: - Status Actions
    @IBAction func labourStatusTapped(_ sender: UIButton) {
        resetLabourButtons()
        sender.backgroundColor = .systemGreen
        
        if sender == labourCostpaidBtn { labourPaymentStatus = "paid" }
        else if sender == labourCostunpaidBtn { labourPaymentStatus = "unpaid" }
        else { labourPaymentStatus = "deliverpaid" }
    }
    
    @IBAction func productStatusTapped(_ sender: UIButton) {
        resetProductButtons()
        sender.backgroundColor = .systemGreen
        productPaymentStatus = (sender == productcostpaidBtn) ? "paid" : "unpaid"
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
                  let shop = shopNameDD.text, !shop.isEmpty else {
                // Show alert: Fill all product fields
                return
            }

            let newProduct = LocalProduct(productName: name, partPrice: price, shopName: shop)
            localProducts.append(newProduct)
            
            saveToUserDefaults()
            productsTableView.reloadData()
            updateTotalCosts()
            updateProductsHeight()
            let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            totalProductPrice.text = "PKR \(totalPartsCost)"
            // Clear fields for next entry
            ProductNameTF.text = ""
            partPriceTf.text = ""
        }
        
        // Helper to sum up all local parts to update the profit label
        private func updateTotalCosts() {
            let totalPartsCost = localProducts.reduce(0) { $0 + $1.partPrice }
            let amountPaid = Double(amountPaidTF.text ?? "0") ?? 0.0
            totalProfit.text = "Total Profit: PKR \(amountPaid - totalPartsCost)"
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
