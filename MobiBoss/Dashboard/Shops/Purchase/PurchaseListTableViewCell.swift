//
//  PurchaseListTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 24/02/2026.
//

import UIKit

class PurchaseListTableViewCell: UITableViewCell {

    @IBOutlet weak var shopName: UILabel!
    @IBOutlet weak var itemNamelb: UILabel!
    @IBOutlet weak var itemCostlb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var paymentStatusLblb: UILabel!
    @IBOutlet weak var paymentStatusView: UIView!
    @IBOutlet weak var bgView: UIView!
    var onDeleteTapped: (() -> Void)?

    /// Badge shown on the purchase that was the latest one when the shop was
    /// last paid a lump sum (half or full).
    private let lastPaymentView = UIView()
    private let lastPaymentLabel = UILabel()

    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    private static let stampDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy"
        return formatter
    }()

    override func awakeFromNib() {
        super.awakeFromNib()
        bgView.layer.cornerRadius = 10
        bgView.layer.shadowOpacity = 0.1
        bgView.layer.shadowRadius = 4
        bgView.layer.shadowOffset = CGSize(width: 0, height: 2)
        paymentStatusView.layer.cornerRadius = paymentStatusView.frame.height / 2
        setupLastPaymentBadge()
    }

    private func setupLastPaymentBadge() {
        lastPaymentView.translatesAutoresizingMaskIntoConstraints = false
        lastPaymentView.layer.cornerRadius = 11
        lastPaymentView.isHidden = true
        bgView.addSubview(lastPaymentView)

        lastPaymentLabel.translatesAutoresizingMaskIntoConstraints = false
        lastPaymentLabel.font = UIFont(name: "Georgia-Bold", size: 12) ?? .boldSystemFont(ofSize: 12)
        lastPaymentLabel.textColor = .white
        lastPaymentLabel.textAlignment = .center
        lastPaymentLabel.adjustsFontSizeToFitWidth = true
        lastPaymentLabel.minimumScaleFactor = 0.7
        // Let the label shrink instead of pushing into the date label.
        lastPaymentLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        lastPaymentView.addSubview(lastPaymentLabel)

        NSLayoutConstraint.activate([
            lastPaymentView.trailingAnchor.constraint(equalTo: bgView.trailingAnchor, constant: -10),
            lastPaymentView.bottomAnchor.constraint(equalTo: bgView.bottomAnchor, constant: -6),
            lastPaymentView.heightAnchor.constraint(equalToConstant: 22),
            lastPaymentView.leadingAnchor.constraint(greaterThanOrEqualTo: datelb.trailingAnchor, constant: 8),

            lastPaymentLabel.leadingAnchor.constraint(equalTo: lastPaymentView.leadingAnchor, constant: 8),
            lastPaymentLabel.trailingAnchor.constraint(equalTo: lastPaymentView.trailingAnchor, constant: -8),
            lastPaymentLabel.topAnchor.constraint(equalTo: lastPaymentView.topAnchor),
            lastPaymentLabel.bottomAnchor.constraint(equalTo: lastPaymentView.bottomAnchor)
        ])
    }

    private func showLastPayment(_ stamp: PurchasePaymentStamp?) {
        guard let stamp = stamp else {
            lastPaymentView.isHidden = true
            lastPaymentLabel.text = nil
            return
        }

        let amount = PurchaseListTableViewCell.amountFormatter.string(from: NSNumber(value: stamp.amount)) ?? "\(stamp.amount)"
        let day = PurchaseListTableViewCell.stampDateFormatter.string(from: stamp.date)
        let tag = stamp.isFullSettlement ? "FULL PAID" : "PART PAID"
        var text = "\(tag) PKR \(amount) • \(day)"
        if stamp.earlierPaymentsCount > 0 {
            text += " +\(stamp.earlierPaymentsCount)"
        }

        lastPaymentLabel.text = text
        lastPaymentView.backgroundColor = stamp.isFullSettlement ? .systemGreen : .systemOrange
        lastPaymentView.isHidden = false
    }

    func configure(with item: PurchaseItem) {
        // This label shows the device the part was bought for, not the shop.
        let device = item.deviceModel ?? ""
        shopName.text = device.isEmpty ? "-" : device
        itemNamelb.text = item.itemName
        itemCostlb.text = "PKR \(item.itemCost)"
        paymentStatusLblb.text = item.status.uppercased()
        
        // --- Date Formatting Fix ---
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MMM-yyyy" // Example: 24-Feb-2026
        datelb.text = formatter.string(from: item.date)
        // ----------------------------

        showLastPayment(item.lastPayment)
        
        // Dynamic color based on status
        if item.status.lowercased() == "paid" {
            paymentStatusView.backgroundColor = .systemGreen
            paymentStatusLblb.textColor = .white
        } else if item.status.lowercased() == "unpaid" {
            paymentStatusView.backgroundColor = .systemRed
            paymentStatusLblb.textColor = .white
        }
        else
        {
            paymentStatusView.backgroundColor = .systemYellow
            paymentStatusLblb.textColor = .white
        }
    }
    
    @IBAction func deleteAction(_ sender: UIButton) {
            // Trigger the closure when the button is pressed
            onDeleteTapped?()
        }
    
}
