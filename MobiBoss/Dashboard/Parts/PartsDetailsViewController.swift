//
//  PartsDetailsViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 04/02/2026.
//

import UIKit
import FirebaseFirestore

class PartsDetailsViewController: UIViewController {

    @IBOutlet weak var partNameTf: UILabel!
    @IBOutlet weak var shopNameTf: UILabel!
    @IBOutlet weak var costTf: UILabel!
    @IBOutlet weak var sourceType: UILabel!
    @IBOutlet weak var purchaserDropDown: UILabel!
    @IBOutlet weak var statusType: UILabel!
    @IBOutlet weak var datePicker: UILabel!
    @IBOutlet weak var statusView: UIView!
    @IBOutlet weak var paybtn: UIButton!
    
    var parts: Part?
    let db = Firestore.firestore()
    var partListener: ListenerRegistration?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setUpUI()
        observePartChanges()
    }
    
    deinit {
        partListener?.remove()
    }
    
    // 1. Listen for real-time updates (important if edited from another screen)
    func observePartChanges() {
        guard let id = parts?.id else { return }
        
        partListener = db.collection("Parts").document(id).addSnapshotListener { [weak self] snapshot, error in
            guard let self = self, let data = snapshot?.data(), snapshot?.exists == true else { return }
            
            let id = snapshot!.documentID
            let name = data["partName"] as? String ?? ""
            let source = data["source"] as? String ?? ""
            let shop = data["shopName"] as? String ?? ""
            let cost = data["cost"] as? Double ?? 0.0
            let purchaser = data["purchaser"] as? String ?? ""
            let status = data["status"] as? String ?? ""
            let timestamp = data["date"] as? Timestamp
            
            // Update local object
            self.parts = Part(id: id, partName: name, source: source, shopName: shop, cost: cost, purchaser: purchaser, status: status, date: timestamp?.dateValue() ?? Date())
            
            DispatchQueue.main.async {
                self.setUpUI()
            }
        }
    }
    
    func setUpUI() {
        guard let currentPart = parts else { return }
        
        partNameTf.text = currentPart.partName
        shopNameTf.text = currentPart.source == "Internal Stock" ? "MobiBoss Inventory" : currentPart.shopName
        costTf.text = "PKR \(currentPart.cost)"
        sourceType.text = currentPart.source
        purchaserDropDown.text = currentPart.purchaser
        statusType.text = currentPart.status
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        datePicker.text = formatter.string(from: currentPart.date)
        
        // Dynamic UI based on Status
        paybtn.isHidden = false
        if currentPart.status == "Unpaid" {
            statusView.backgroundColor = .systemRed
            paybtn.setTitle("Mark as PAID", for: .normal)
        } else if currentPart.status == "Return" {
            statusView.backgroundColor = .systemYellow
            paybtn.setTitle("Check Return", for: .normal)
        } else {
            statusView.backgroundColor = .systemGreen
            paybtn.isHidden = true // Hide pay button if already paid
        }
    }

    // 2. Pay Button Logic (Quick Status Update)
    @IBAction func payBtnTapped(_ sender: Any) {
        guard let id = parts?.id else { return }
        
        db.collection("Parts").document(id).updateData(["status": "PAID"]) { error in
            if let err = error {
                print("Update failed: \(err.localizedDescription)")
            }
        }
    }

    // 3. Edit Logic
    @IBAction func editBtnTapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let editVC = storyBoard.instantiateViewController(withIdentifier: "AddPartsViewController") as! AddPartsViewController
        editVC.partToEdit = parts // Passing the object
        editVC.modalPresentationStyle = .fullScreen
        self.present(editVC, animated: true)
    }

    // 4. Delete Logic
    @IBAction func deleteBtnTapped(_ sender: Any) {
        let alert = UIAlertController(title: "Delete Part", message: "Are you sure? This will remove the part from your records.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { _ in
            if let id = self.parts?.id {
                self.db.collection("Parts").document(id).delete { _ in
                    self.dismiss(animated: true)
                }
            }
        }))
        present(alert, animated: true)
    }

    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
    
    
    @IBAction func returnBtnTapped(_ sender: Any) {
        guard let id = parts?.id else { return }
        
        let alert = UIAlertController(title: "Return Item?",
                                      message: "This will set the status to RETURN and the cost to 0. Are you sure?",
                                      preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Confirm Return", style: .destructive, handler: { _ in
            
            // Update both the status and the cost in Firestore
            let returnData: [String: Any] = [
                "status": "RETURN",
                "cost": 0.0
            ]
            
            self.db.collection("Parts").document(id).updateData(returnData) { error in
                if let err = error {
                    print("Return failed: \(err.localizedDescription)")
                } else {
                    print("Item returned successfully and cost zeroed out.")
                    // The SnapshotListener will automatically update the UI colors
                }
            }
        }))
        
        present(alert, animated: true)
    }
}
