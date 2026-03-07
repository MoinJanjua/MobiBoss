//
//  PartListViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 04/02/2026.
//

import UIKit
import FirebaseFirestore
import FirebaseAuth

class PartListViewController: UIViewController, UITableViewDelegate, UITableViewDataSource {
    
    @IBOutlet weak var tv: UITableView!
    @IBOutlet weak var addbtn: UIButton!
    @IBOutlet weak var nodataImage: UIImageView! // Make sure to connect this
    
    let db = Firestore.firestore()
    var parts: [Part] = []
    var listener: ListenerRegistration?

    override func viewDidLoad() {
        super.viewDidLoad()
        tv.delegate = self
        tv.dataSource = self
        
        if let btn = addbtn {
            roundCorner(button: btn)
        }
        
       
    }
    
    override func viewWillAppear(_ animated: Bool) {
        fetchPartsRealtime()
    }
    
    deinit {
        listener?.remove()
    }

    func fetchPartsRealtime() {
        guard let ownerID = Auth.auth().currentUser?.uid else { return }

        // Order by date so newest parts appear at the top
        listener = db.collection("Parts")
            .whereField("owner_id", isEqualTo: ownerID)
            .order(by: "date", descending: true)
            .addSnapshotListener { (querySnapshot, error) in
                
                if let err = error {
                    print("Error fetching parts: \(err.localizedDescription)")
                    return
                }

                self.parts.removeAll()

                for document in querySnapshot!.documents {
                    let data = document.data()
                    let id = document.documentID
                    let name = data["partName"] as? String ?? ""
                    let source = data["source"] as? String ?? ""
                    let shop = data["shopName"] as? String ?? ""
                    let cost = data["cost"] as? Double ?? 0.0
                    let purchaser = data["purchaser"] as? String ?? ""
                    let status = data["status"] as? String ?? ""
                    let timestamp = data["date"] as? Timestamp
                    let dateValue = timestamp?.dateValue() ?? Date()

                    let newPart = Part(id: id,
                                       partName: name,
                                       source: source,
                                       shopName: shop,
                                       cost: cost,
                                       purchaser: purchaser,
                                       status: status,
                                       date: dateValue)
                    
                    self.parts.append(newPart)
                }

                DispatchQueue.main.async {
                    self.nodataImage?.isHidden = !self.parts.isEmpty
                    self.tv.reloadData()
                }
            }
    }

    // MARK: - TableView Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return parts.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath) as! PartListTableViewCell
        
        let part = parts[indexPath.row]
        
        cell.partNamelb.text = part.partName
        cell.shopNamelb.text = part.source == "External Shop" ? "Shop: \(part.shopName)" : "Source: Internal Stock"
        cell.purchaserlb.text = "Purchased By: \(part.purchaser)"
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM, hh:mm a"
        cell.datelb.text = formatter.string(from: part.date)

        // Status Logic
        cell.statuslb.text = part.status
        switch part.status {
        case "Unpaid":
            cell.statusView.backgroundColor = .systemRed
        case "Return":
            cell.statusView.backgroundColor = .systemYellow
        default:
            cell.statusView.backgroundColor = .systemGreen
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 115
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let part = parts[indexPath.row]
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let detailsVC = storyBoard.instantiateViewController(withIdentifier: "PartsDetailsViewController") as! PartsDetailsViewController
        
        // Pass the dynamic part object
        detailsVC.parts = part
        
        detailsVC.modalPresentationStyle = .fullScreen
        detailsVC.modalTransitionStyle = .crossDissolve
        present(detailsVC, animated: true, completion: nil)
    }

    @IBAction func addbtntapped(_ sender: Any) {
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        let addVC = storyBoard.instantiateViewController(withIdentifier: "AddPartsViewController") as! AddPartsViewController
        addVC.modalPresentationStyle = .fullScreen
        self.present(addVC, animated: true, completion: nil)
    }
    
    @IBAction func backbtntapped(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
}
