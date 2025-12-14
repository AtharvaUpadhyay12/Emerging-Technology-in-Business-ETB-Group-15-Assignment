-- IndiGoDB - Complete Schema

CREATE DATABASE IF NOT EXISTS IndiGoDB;
USE IndiGoDB;

-- ---------- Airports ----------
CREATE TABLE Airports (
  airport_code CHAR(3) PRIMARY KEY, 
  name VARCHAR(100) NOT NULL,
  city VARCHAR(60) NOT NULL,
  state VARCHAR(60),
  country VARCHAR(60) NOT NULL,
  timezone VARCHAR(50)
) ENGINE=InnoDB;

-- ---------- Aircraft ----------
CREATE TABLE Aircraft (
  aircraft_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tail_number VARCHAR(20) UNIQUE,
  model VARCHAR(50) NOT NULL,
  total_seats SMALLINT UNSIGNED NOT NULL,
  first_flight DATE
) ENGINE=InnoDB;

-- ---------- Routes ----------
CREATE TABLE Routes (
  route_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  origin CHAR(3) NOT NULL,
  destination CHAR(3) NOT NULL,
  distance_km INT UNSIGNED,
  CONSTRAINT fk_route_origin FOREIGN KEY (origin) REFERENCES Airports(airport_code),
  CONSTRAINT fk_route_dest FOREIGN KEY (destination) REFERENCES Airports(airport_code),
  CONSTRAINT chk_route_diff CHECK (origin <> destination)
) ENGINE=InnoDB;

-- ---------- Flights (flight number mapping to route) ----------
CREATE TABLE Flights (
  flight_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  flight_no VARCHAR(10) NOT NULL UNIQUE,
  route_id INT UNSIGNED NOT NULL,
  scheduled_duration_minutes SMALLINT UNSIGNED,
  CONSTRAINT fk_flight_route FOREIGN KEY (route_id) REFERENCES Routes(route_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- ScheduledFlights (flight instances) ----------
CREATE TABLE ScheduledFlights (
  sched_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  flight_id INT UNSIGNED NOT NULL,
  aircraft_id INT UNSIGNED,
  departure_datetime DATETIME NOT NULL,
  arrival_datetime DATETIME NOT NULL,
  status ENUM('SCHEDULED','DELAYED','CANCELLED','COMPLETED') DEFAULT 'SCHEDULED',
  CONSTRAINT fk_sched_flight FOREIGN KEY (flight_id) REFERENCES Flights(flight_id) ON DELETE CASCADE,
  CONSTRAINT fk_sched_aircraft FOREIGN KEY (aircraft_id) REFERENCES Aircraft(aircraft_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------- Seats (seatmap per aircraft) ----------
CREATE TABLE Seats (
  seat_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  aircraft_id INT UNSIGNED NOT NULL,
  seat_code VARCHAR(6) NOT NULL, -- e.g., 12A
  seat_class ENUM('ECONOMY','PREMIUM','BUSINESS') DEFAULT 'ECONOMY',
  is_window BOOLEAN DEFAULT FALSE,
  is_aisle BOOLEAN DEFAULT FALSE,
  CONSTRAINT fk_seat_aircraft FOREIGN KEY (aircraft_id) REFERENCES Aircraft(aircraft_id) ON DELETE CASCADE,
  UNIQUE (aircraft_id, seat_code)
) ENGINE=InnoDB;

-- ---------- FareClasses ----------
CREATE TABLE FareClasses (
  fare_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(40) NOT NULL,
  refundable BOOLEAN DEFAULT FALSE,
  baggage_allowance_kg SMALLINT UNSIGNED DEFAULT 15
) ENGINE=InnoDB;

-- ---------- Passengers ----------
CREATE TABLE Passengers (
  passenger_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(50) NOT NULL,
  last_name VARCHAR(50),
  dob DATE,
  gender ENUM('M','F','O'),
  email VARCHAR(120),
  phone VARCHAR(15)
) ENGINE=InnoDB;

-- ---------- Bookings ----------
CREATE TABLE Bookings (
  booking_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_code VARCHAR(12) UNIQUE, -- PNR-like
  booked_by BIGINT UNSIGNED, -- passenger who made booking
  booking_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  status ENUM('PENDING','CONFIRMED','CANCELLED') DEFAULT 'PENDING',
  total_amount DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_booking_by FOREIGN KEY (booked_by) REFERENCES Passengers(passenger_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------- Tickets ----------
CREATE TABLE Tickets (
  ticket_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id BIGINT UNSIGNED NOT NULL,
  sched_id BIGINT UNSIGNED NOT NULL,
  passenger_id BIGINT UNSIGNED NOT NULL,
  seat_id BIGINT UNSIGNED, -- can be NULL until check-in
  fare_id INT UNSIGNED NOT NULL,
  ticket_price DECIMAL(10,2) NOT NULL,
  ticket_status ENUM('BOOKED','CHECKED_IN','BOARDED','CANCELLED') DEFAULT 'BOOKED',
  CONSTRAINT fk_tkt_booking FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE,
  CONSTRAINT fk_tkt_sched FOREIGN KEY (sched_id) REFERENCES ScheduledFlights(sched_id) ON DELETE CASCADE,
  CONSTRAINT fk_tkt_passenger FOREIGN KEY (passenger_id) REFERENCES Passengers(passenger_id) ON DELETE CASCADE,
  CONSTRAINT fk_tkt_seat FOREIGN KEY (seat_id) REFERENCES Seats(seat_id) ON DELETE SET NULL,
  CONSTRAINT fk_tkt_fare FOREIGN KEY (fare_id) REFERENCES FareClasses(fare_id)
) ENGINE=InnoDB;

-- ---------- Payments ----------
CREATE TABLE Payments (
  payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  booking_id BIGINT UNSIGNED NOT NULL,
  paid_on DATETIME DEFAULT CURRENT_TIMESTAMP,
  amount DECIMAL(12,2) NOT NULL,
  method ENUM('CARD','NET_BANKING','UPI','WALLET') DEFAULT 'CARD',
  status ENUM('SUCCESS','FAILED','PENDING') DEFAULT 'PENDING',
  CONSTRAINT fk_pay_booking FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Crew ----------
CREATE TABLE Crew (
  crew_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80) NOT NULL,
  role ENUM('PILOT','CO_PILOT','CABIN','GROUND') NOT NULL,
  license_no VARCHAR(80)
) ENGINE=InnoDB;

-- ---------- FlightCrew (assignment) ----------
CREATE TABLE FlightCrew (
  fc_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sched_id BIGINT UNSIGNED NOT NULL,
  crew_id INT UNSIGNED NOT NULL,
  assigned_role VARCHAR(40),
  CONSTRAINT fk_fc_sched FOREIGN KEY (sched_id) REFERENCES ScheduledFlights(sched_id) ON DELETE CASCADE,
  CONSTRAINT fk_fc_crew FOREIGN KEY (crew_id) REFERENCES Crew(crew_id) ON DELETE CASCADE,
  UNIQUE (sched_id, crew_id)
) ENGINE=InnoDB;

-- ---------- Simple Indexes ----------
CREATE INDEX idx_sched_dep ON ScheduledFlights(departure_datetime);
CREATE INDEX idx_tickets_sched ON Tickets(sched_id);
CREATE INDEX idx_passenger_email ON Passengers(email(80));


-- 1. Insert Airports
INSERT INTO Airports (airport_code, name, city, state, country, timezone) VALUES
('DEL', 'Indira Gandhi International Airport', 'New Delhi', 'Delhi', 'India', 'Asia/Kolkata'),
('BOM', 'Chhatrapati Shivaji Maharaj International Airport', 'Mumbai', 'Maharashtra', 'India', 'Asia/Kolkata'),
('BLR', 'Kempegowda International Airport', 'Bengaluru', 'Karnataka', 'India', 'Asia/Kolkata'),
('MAA', 'Chennai International Airport', 'Chennai', 'Tamil Nadu', 'India', 'Asia/Kolkata'),
('CCU', 'Netaji Subhash Chandra Bose International Airport', 'Kolkata', 'West Bengal', 'India', 'Asia/Kolkata'),
('HYD', 'Rajiv Gandhi International Airport', 'Hyderabad', 'Telangana', 'India', 'Asia/Kolkata'),
('AMD', 'Sardar Vallabhbhai Patel International Airport', 'Ahmedabad', 'Gujarat', 'India', 'Asia/Kolkata'),
('COK', 'Cochin International Airport', 'Kochi', 'Kerala', 'India', 'Asia/Kolkata'),
('GOI', 'Dabolim Airport', 'Goa', 'Goa', 'India', 'Asia/Kolkata'),
('PNQ', 'Pune Airport', 'Pune', 'Maharashtra', 'India', 'Asia/Kolkata');

-- 2. Insert Aircraft 
INSERT INTO Aircraft (tail_number, model, total_seats, first_flight) VALUES
('VT-IFA', 'Airbus A320neo', 180, '2019-05-10'),
('VT-IFB', 'Airbus A320neo', 180, '2019-06-15'),
('VT-IFC', 'Airbus A321neo', 220, '2020-01-20'),
('VT-IFD', 'ATR 72-600', 72, '2018-11-05'),
('VT-IFE', 'Airbus A320neo', 180, '2021-03-12'),
('VT-IFF', 'Airbus A321neo', 220, '2021-07-22'),
('VT-IFG', 'ATR 72-600', 72, '2019-09-30'),
('VT-IFH', 'Airbus A320ce', 180, '2017-04-14'),
('VT-IFI', 'Airbus A320neo', 180, '2022-02-18'),
('VT-IFJ', 'Boeing 777-300ER', 400, '2023-01-01');

-- 3. Insert Routes 
INSERT INTO Routes (origin, destination, distance_km) VALUES
('DEL', 'BOM', 1148),
('BOM', 'DEL', 1148),
('DEL', 'BLR', 1740),
('BLR', 'DEL', 1740),
('BOM', 'MAA', 1028),
('MAA', 'CCU', 1366),
('HYD', 'AMD', 876),
('BLR', 'COK', 367),
('DEL', 'GOI', 1500),
('PNQ', 'DEL', 1173);

-- 4. Insert Flights 
INSERT INTO Flights (flight_no, route_id, scheduled_duration_minutes) VALUES
('6E 101', 1, 135), -- DEL-BOM
('6E 102', 2, 135), -- BOM-DEL
('6E 205', 3, 165), -- DEL-BLR
('6E 206', 4, 165), -- BLR-DEL
('6E 354', 5, 120), -- BOM-MAA
('6E 442', 6, 140), -- MAA-CCU
('6E 561', 7, 105), -- HYD-AMD
('6E 612', 8, 60),  -- BLR-COK
('6E 789', 9, 150), -- DEL-GOI
('6E 821', 10, 130); -- PNQ-DEL

-- 5. Insert ScheduledFlights 
INSERT INTO ScheduledFlights (flight_id, aircraft_id, departure_datetime, arrival_datetime, status) VALUES
(1, 1, '2023-10-25 06:00:00', '2023-10-25 08:15:00', 'COMPLETED'),
(2, 2, '2023-10-25 09:00:00', '2023-10-25 11:15:00', 'COMPLETED'),
(3, 1, '2023-10-25 14:00:00', '2023-10-25 16:45:00', 'SCHEDULED'),
(4, 3, '2023-10-26 07:00:00', '2023-10-26 09:45:00', 'SCHEDULED'),
(5, 4, '2023-10-26 10:30:00', '2023-10-26 12:30:00', 'DELAYED'),
(6, 5, '2023-10-27 18:00:00', '2023-10-27 20:20:00', 'SCHEDULED'),
(7, 1, '2023-10-27 05:30:00', '2023-10-27 07:15:00', 'CANCELLED'),
(8, 6, '2023-10-28 11:00:00', '2023-10-28 12:00:00', 'SCHEDULED'),
(9, 2, '2023-10-28 15:45:00', '2023-10-28 18:15:00', 'SCHEDULED'),
(10, 3, '2023-10-29 22:00:00', '2023-10-30 00:10:00', 'SCHEDULED');

-- 6. Insert Seats 
INSERT INTO Seats (aircraft_id, seat_code, seat_class, is_window, is_aisle) VALUES
(1, '1A', 'PREMIUM', 1, 0),
(1, '1B', 'PREMIUM', 0, 0),
(1, '1C', 'PREMIUM', 0, 1),
(1, '1D', 'PREMIUM', 0, 1),
(1, '1E', 'PREMIUM', 0, 0),
(1, '1F', 'PREMIUM', 1, 0),
(1, '2A', 'ECONOMY', 1, 0),
(1, '2B', 'ECONOMY', 0, 0),
(1, '2C', 'ECONOMY', 0, 1),
(1, '2D', 'ECONOMY', 0, 1);

-- 7. Insert FareClasses
INSERT INTO FareClasses (name, refundable, baggage_allowance_kg) VALUES
('Economy Saver', 0, 15),
('Economy Flexi', 1, 15),
('Super 6E', 1, 25),
('Corporate', 1, 15),
('Student Special', 0, 25),
('Senior Citizen', 0, 15),
('Armed Forces', 0, 20),
('Family Fare', 0, 15),
('Unaccompanied Minor', 0, 15),
('Staff Travel', 1, 30);

-- 8. Insert Passengers 
INSERT INTO Passengers (first_name, last_name, dob, gender, email, phone) VALUES
('Aarav', 'Sharma', '1990-05-12', 'M', 'aarav.sharma@example.com', '9876543210'),
('Vihaan', 'Verma', '1985-08-23', 'M', 'vihaan.v@example.com', '9898989898'),
('Aditi', 'Gupta', '1992-11-30', 'F', 'aditi.g@example.com', '9123456789'),
('Diya', 'Iyer', '1995-02-14', 'F', 'diya.iyer@example.com', '9000000001'),
('Rohan', 'Mehta', '1988-07-07', 'M', 'rohan.m@example.com', '9000000002'),
('Ananya', 'Reddy', '1999-12-01', 'F', 'ananya.reddy@example.com', '9000000003'),
('Kabir', 'Singh', '1982-03-25', 'M', 'kabir.singh@example.com', '9000000004'),
('Saanvi', 'Patel', '1994-06-18', 'F', 'saanvi.p@example.com', '9000000005'),
('Arjun', 'Nair', '1991-09-09', 'M', 'arjun.nair@example.com', '9000000006'),
('Ishaan', 'Malhotra', '2000-01-15', 'M', 'ishaan.m@example.com', '9000000007');

-- 9. Insert Bookings
INSERT INTO Bookings (booking_code, booked_by, status, total_amount) VALUES
('PNR101', 1, 'CONFIRMED', 4500.00),
('PNR102', 2, 'CONFIRMED', 5200.00),
('PNR103', 3, 'PENDING', 3000.00),
('PNR104', 4, 'CANCELLED', 4000.00),
('PNR105', 5, 'CONFIRMED', 8500.00),
('PNR106', 6, 'CONFIRMED', 3200.00),
('PNR107', 7, 'PENDING', 6000.00),
('PNR108', 8, 'CONFIRMED', 4100.00),
('PNR109', 9, 'CONFIRMED', 2800.00),
('PNR110', 10, 'CONFIRMED', 7500.00);

-- 10. Insert Tickets
INSERT INTO Tickets (booking_id, sched_id, passenger_id, seat_id, fare_id, ticket_price, ticket_status) VALUES
(1, 1, 1, 1, 1, 4500.00, 'CHECKED_IN'), 
(2, 1, 2, 2, 2, 5200.00, 'BOOKED'),     
(3, 2, 3, NULL, 1, 3000.00, 'BOOKED'),   
(4, 3, 4, 3, 3, 4000.00, 'CANCELLED'),
(5, 1, 5, 4, 1, 8500.00, 'BOARDED'),
(6, 4, 6, NULL, 1, 3200.00, 'BOOKED'),
(7, 5, 7, NULL, 2, 6000.00, 'BOOKED'),
(8, 1, 8, 5, 1, 4100.00, 'CHECKED_IN'),
(9, 6, 9, NULL, 1, 2800.00, 'BOOKED'),
(10, 1, 10, 6, 3, 7500.00, 'BOARDED');

-- 11. Insert Payments
INSERT INTO Payments (booking_id, amount, method, status) VALUES
(1, 4500.00, 'UPI', 'SUCCESS'),
(2, 5200.00, 'CARD', 'SUCCESS'),
(3, 3000.00, 'NET_BANKING', 'PENDING'),
(4, 4000.00, 'WALLET', 'FAILED'),
(5, 8500.00, 'CARD', 'SUCCESS'),
(6, 3200.00, 'UPI', 'SUCCESS'),
(7, 6000.00, 'CARD', 'PENDING'),
(8, 4100.00, 'NET_BANKING', 'SUCCESS'),
(9, 2800.00, 'UPI', 'SUCCESS'),
(10, 7500.00, 'CARD', 'SUCCESS');

-- 12. Insert Crew
INSERT INTO Crew (name, role, license_no) VALUES
('Capt. Rajesh Kumar', 'PILOT', 'IND-ATPL-1234'),
('Capt. Sneha Kapoor', 'PILOT', 'IND-ATPL-5678'),
('Vikram Singh', 'CO_PILOT', 'IND-CPL-9012'),
('Pooja Das', 'CO_PILOT', 'IND-CPL-3456'),
('Neha Sharma', 'CABIN', 'IND-CC-1111'),
('Amit Verma', 'CABIN', 'IND-CC-2222'),
('Riya Sen', 'CABIN', 'IND-CC-3333'),
('Karan Johar', 'GROUND', 'IND-GS-4444'),
('Suresh Raina', 'GROUND', 'IND-GS-5555'),
('Manoj Bajpayee', 'PILOT', 'IND-ATPL-9999');

-- 13. Insert FlightCrew 
INSERT INTO FlightCrew (sched_id, crew_id, assigned_role) VALUES
(1, 1, 'Captain'),      -- Flight 1, Rajesh
(1, 3, 'First Officer'), -- Flight 1, Vikram
(1, 5, 'Cabin Lead'),   -- Flight 1, Neha
(1, 6, 'Attendant'),    -- Flight 1, Amit
(2, 2, 'Captain'),      -- Flight 2, Sneha
(2, 4, 'First Officer'), -- Flight 2, Pooja
(2, 7, 'Cabin Lead'),   -- Flight 2, Riya
(3, 10, 'Captain'),     -- Flight 3, Manoj
(3, 3, 'First Officer'), -- Flight 3, Vikram (Working another flight later)
(4, 1, 'Captain');      -- Flight 4, Rajesh (Next day)

-- Example Queries
-- 1. List scheduled flights with route and departure
SELECT s.sched_id, f.flight_no, a1.city AS origin, a2.city AS destination,
       s.departure_datetime, s.arrival_datetime, s.status
FROM ScheduledFlights s
JOIN Flights f ON s.flight_id = f.flight_id
JOIN Routes r ON f.route_id = r.route_id
JOIN Airports a1 ON r.origin = a1.airport_code
JOIN Airports a2 ON r.destination = a2.airport_code
ORDER BY s.departure_datetime;

-- 2. Passenger booking history
SELECT b.booking_id, b.booking_code, p.first_name, p.last_name, b.total_amount, b.status, b.booking_time
FROM Bookings b
JOIN Passengers p ON b.booked_by = p.passenger_id
WHERE p.passenger_id = 1;

-- 3. Tickets for a scheduled flight (who's on board)
SELECT t.ticket_id, CONCAT(p.first_name,' ',p.last_name) AS passenger, t.ticket_price, t.ticket_status, s.seat_code
FROM Tickets t
JOIN Passengers p ON t.passenger_id = p.passenger_id
LEFT JOIN Seats s ON t.seat_id = s.seat_id
WHERE t.sched_id = 1;