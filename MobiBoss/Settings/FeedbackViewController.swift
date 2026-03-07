//
//  FeedbackViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 14/02/2026.
//

import UIKit
import MessageUI

class FeedbackViewController: UIViewController ,MFMailComposeViewControllerDelegate{
    
    @IBOutlet weak var feedbackTextView: UITextView!
      @IBOutlet weak var descLb: UILabel!
      @IBOutlet weak var contView: UIView!
      @IBOutlet weak var donebtn: UIButton!
      
          
          var starButtons: [UIButton] = []
          var selectedRating: Int = 0
          
          override func viewDidLoad() {
              super.viewDidLoad()
              let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
              view.addGestureRecognizer(tapGesture)
              setupFeedbackTextView()
              setupStarButtons()
             
          }
          
          @objc func dismissKeyboard() {
              view.endEditing(true)
              feedbackTextView.resignFirstResponder()
          }
          
          func setupFeedbackTextView() {
              feedbackTextView.layer.borderWidth = 1.0
              feedbackTextView.layer.borderColor = UIColor.black.cgColor
              feedbackTextView.layer.cornerRadius = 10.0
              feedbackTextView.clipsToBounds = true
          }
          
          func setupStarButtons() {
              let buttonWidth: CGFloat = 50
              let spacing: CGFloat = 10
              
              
              for i in 0..<5 {
                  let starButton = UIButton(type: .custom)
                  starButton.frame = CGRect(x: 20 + CGFloat(i) * (buttonWidth + spacing), y: descLb.frame.maxY + 20 , width: 100, height: 100)
                  starButton.setImage(UIImage(systemName: "star"), for: .normal)
                  starButton.setImage(UIImage(systemName: "star.fill"), for: .selected)
                  starButton.tag = i + 1 // Set tag starting from 1
                  starButton.addTarget(self, action: #selector(starButtonTapped(_:)), for: .touchUpInside)
                  starButton.tintColor = UIColor.systemYellow
                  starButtons.append(starButton)
                  contView.addSubview(starButton)
              }
          }
          
          @IBAction func backbtnPressed(_ sender:UIButton)
          {
              self.dismiss(animated: true)
          }
          
          @IBAction func savebtnPressed(_ sender:UIButton)
          {
              submitButtonTapped()
          }
          
          @objc func starButtonTapped(_ sender: UIButton) {
              selectedRating = sender.tag
              
              for button in starButtons {
                  button.isSelected = button.tag <= selectedRating
              }
          }
          
    func submitButtonTapped() {
            guard selectedRating > 0, !feedbackTextView.text.isEmpty else {
                let alert = UIAlertController(title: "Alert!", message: "Please provide both feedback and a rating.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                present(alert, animated: true)
                return
            }

            if MFMailComposeViewController.canSendMail() {
                let mailVC = MFMailComposeViewController()
                mailVC.mailComposeDelegate = self
                mailVC.setToRecipients(["janjuamoin9@gmail.com"]) // Your email
                mailVC.setSubject("App Feedback – MobiBoss")
                let body = "Rating: \(selectedRating)/5\n\nFeedback:\n\(feedbackTextView.text ?? "")"
                mailVC.setMessageBody(body, isHTML: false)
                
                self.present(mailVC, animated: true)
            } else {
                let email = "janjuamoin9@gmail.com"
                    let subject = "App Feedback – MobiBoss"
                    let body = "Rating: \(selectedRating)/5\n\nFeedback:\n\(feedbackTextView.text ?? "")"
                    
                    let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    
                    if let url = URL(string: "mailto:\(email)?subject=\(encodedSubject)&body=\(encodedBody)") {
                        UIApplication.shared.open(url)
                    }
            }
        }

        // Delegate method
        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            controller.dismiss(animated: true)
            
            if result == .sent {
                let alert = UIAlertController(title: "Thank You!", message: "Your feedback has been sent.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                    self.feedbackTextView.text = ""
                    self.selectedRating = 0
                    for button in self.starButtons {
                        button.isSelected = false
                    }
                })
                present(alert, animated: true)
            }
        }      }
