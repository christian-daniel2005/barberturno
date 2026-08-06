-- ==========================================
-- DISEÑO DE BASE DE DATOS - BARBERTURNO
-- Motor Relacional (Referencial para el Ingeniero)
-- ==========================================

CREATE TABLE users (
    uid VARCHAR(128) PRIMARY KEY,
    email VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    role VARCHAR(20) NOT NULL CHECK (role IN ('client', 'barber', 'admin')),
    photo_url TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE barbers (
    uid VARCHAR(128) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    specialty VARCHAR(255),
    photo_url TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (uid) REFERENCES users(uid) ON DELETE CASCADE
);

CREATE TABLE services (
    id VARCHAR(128) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    duration_minutes INT NOT NULL,
    image_url TEXT,
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE appointments (
    id VARCHAR(128) PRIMARY KEY,
    client_id VARCHAR(128) NOT NULL,
    client_name VARCHAR(255) NOT NULL,
    barber_id VARCHAR(128) NOT NULL,
    barber_name VARCHAR(255) NOT NULL,
    service_id VARCHAR(128) NOT NULL,
    service_name VARCHAR(255) NOT NULL,
    service_price DECIMAL(10,2) NOT NULL,
    date_time TIMESTAMP NOT NULL,
    duration_minutes INT NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('pending', 'confirmed', 'rejected', 'completed', 'cancelled')),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (client_id) REFERENCES users(uid),
    FOREIGN KEY (barber_id) REFERENCES barbers(uid),
    FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE schedules (
    id VARCHAR(128) PRIMARY KEY,
    type VARCHAR(20) NOT NULL CHECK (type IN ('config', 'block')),
    
    -- Campos para 'config'
    open_hour INT,
    close_hour INT,
    slot_minutes INT,
    working_days VARCHAR(50), -- Guardado como JSON o string "1,2,3,4,5,6"
    
    -- Campos para 'block'
    barber_id VARCHAR(128),
    date_time TIMESTAMP,
    FOREIGN KEY (barber_id) REFERENCES barbers(uid)
);
