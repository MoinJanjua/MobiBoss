//
//  ShopListViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 15/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class ShopListViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {

    @IBOutlet weak var addBtn: UIButton!
    @IBOutlet weak var tableView: UITableView! // Ensure this is connected in Storyboard
    @IBOutlet weak var nodataImage: UIImageView! 
    
    let db = Firestore.firestore()
    var shops: [Shop] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        roundCorner(button: addBtn)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        fetchShops()
    }

    func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        // If your cell is in the same Storyboard, ensure the Identifier is "ShopTableViewCell"
    }

    // MARK: - Firebase Fetching
    func fetchShops() {
        guard let userId = Auth.auth().currentUser?.uid else { return }

        db.collection("ShopDetails")
            .whereField("owner_id", isEqualTo: userId)
            .addSnapshotListener { (querySnapshot, error) in
                guard let documents = querySnapshot?.documents else {
                    print("Error fetching shops: \(error?.localizedDescription ?? "Unknown error")")
                    return
                }

                self.shops = documents.compactMap { doc -> Shop? in
                    let data = doc.data()
                    let name = data["shopName"] as? String ?? ""
                    let owner = data["ownerName"] as? String ?? ""
                    let contact = data["contact"] as? String ?? ""
                    let timestamp = data["openingDate"] as? Timestamp ?? Timestamp()
                    
                    return Shop(id: doc.documentID, name: name, ownerName: owner, contact: contact, date: timestamp.dateValue())
                }

                DispatchQueue.main.async {
                    self.nodataImage.isHidden = !self.shops.isEmpty
                    self.tableView.reloadData()
                }
           
            }
    }

    // MARK: - TableView DataSource
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return shops.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! ShopTableViewCell
        let shop = shops[indexPath.row]
        
        cell.shopName.text =  "\(shop.name)"
        cell.customerName.text = "Owner: \(shop.ownerName)"
        cell.contactlb.text = "\(shop.contact)"
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        cell.datelb.text = formatter.string(from: shop.date)
        
        cell.onDeleteTapped = { [weak self] in
                self?.confirmDelete(at: indexPath)
            }
        
        // UI Styling for the cell background
        cell.bgView.layer.cornerRadius = 10
        cell.bgView.layer.shadowColor = UIColor.black.cgColor
        cell.bgView.layer.shadowOffset = CGSize(width: 0, height: 2)
        cell.bgView.layer.shadowOpacity = 0.1
        cell.bgView.layer.shadowRadius = 4
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 94 // Adjust based on your UI design
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
     
        let shop = shops[indexPath.row]
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let vc = storyBoard.instantiateViewController(withIdentifier: "PurchaseListViewController") as! PurchaseListViewController
        vc.selectedShopId = shop.id // The ID from ShopDetails
        vc.selectedShopName = shop.name
        vc.modalPresentationStyle = .fullScreen
        vc.modalTransitionStyle = .crossDissolve
        self.present(vc, animated: true)
        
    }
    
    
    func confirmDelete(at indexPath: IndexPath) {
        let shop = shops[indexPath.row]
        
        let alert = UIAlertController(title: "Delete Shop",
                                      message: "Are you sure you want to delete \(shop.name)?",
                                      preferredStyle: .actionSheet)
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            self.deleteShopFromFirebase(shopId: shop.id, index: indexPath.row)
        }))
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        self.present(alert, animated: true)
    }

    func deleteShopFromFirebase(shopId: String, index: Int) {
        db.collection("ShopDetails").document(shopId).delete { error in
            if let err = error {
                print("Error deleting: \(err.localizedDescription)")
            } else {
                print("Successfully deleted from Firebase")
                // Note: If you have a SnapshotListener, the table will refresh automatically.
                // If not, remove from array and reload:
                // self.shops.remove(at: index)
                // self.tableView.reloadData()
            }
        }
    }

    @IBAction func addBtnTapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let vc = storyBoard.instantiateViewController(withIdentifier: "AddShopViewController") as! AddShopViewController
        vc.modalPresentationStyle = .fullScreen
        vc.modalTransitionStyle = .crossDissolve
        self.present(vc, animated: true)
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
