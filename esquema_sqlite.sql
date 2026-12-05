PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS Incluir;
DROP TABLE IF EXISTS Venta;
DROP TABLE IF EXISTS Surtir;
DROP TABLE IF EXISTS Inventario;
DROP TABLE IF EXISTS Categoria;
DROP TABLE IF EXISTS Productos;
DROP TABLE IF EXISTS ProveedorCorreo;
DROP TABLE IF EXISTS Proveedores;
DROP TABLE IF EXISTS ClienteCorreo;
DROP TABLE IF EXISTS Empleado;
DROP TABLE IF EXISTS Cliente;
DROP TABLE IF EXISTS PersonaTelefono;
DROP TABLE IF EXISTS Persona;

CREATE TABLE Persona (
    Identificador VARCHAR(20) PRIMARY KEY,
    PrimerNombre VARCHAR(50) NOT NULL,
    SegundoNombre VARCHAR(50),
    ApellidoPaterno VARCHAR(50) NOT NULL,
    ApellidoMaterno VARCHAR(50),
    TipoPersona VARCHAR(20) NOT NULL
);

CREATE TABLE Cliente (
    Identificador VARCHAR(20) PRIMARY KEY,
    CONSTRAINT fk_cliente_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Empleado (
    Identificador VARCHAR(20) PRIMARY KEY,
    Puesto VARCHAR(50) NOT NULL,
    CONSTRAINT fk_empleado_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Proveedores (
    Identificador VARCHAR(20) PRIMARY KEY,
    Calle VARCHAR(100),
    Ciudad VARCHAR(50),
    Num_Calle VARCHAR(10),
    CONSTRAINT fk_proveedor_persona FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE PersonaTelefono (
    Identificador VARCHAR(20),
    Telefono VARCHAR(15),
    CONSTRAINT pk_persona_telefono PRIMARY KEY (Identificador, Telefono),
    CONSTRAINT fk_persona_telefono FOREIGN KEY (Identificador)
        REFERENCES Persona (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE ClienteCorreo (
    Identificador VARCHAR(20),
    Correo VARCHAR(100),
    CONSTRAINT pk_cliente_correo PRIMARY KEY (Identificador, Correo),
    CONSTRAINT fk_cliente_correo FOREIGN KEY (Identificador)
        REFERENCES Cliente (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE ProveedorCorreo (
    Identificador VARCHAR(20),
    Correo VARCHAR(100),
    CONSTRAINT pk_proveedor_correo PRIMARY KEY (Identificador, Correo),
    CONSTRAINT fk_proveedor_correo FOREIGN KEY (Identificador)
        REFERENCES Proveedores (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Productos (
    Cod_Barra VARCHAR(50) PRIMARY KEY,
    Nombre VARCHAR(100) NOT NULL,
    Marca VARCHAR(50),
    Precio DECIMAL(10,2) NOT NULL CHECK (Precio >= 0)
);

CREATE TABLE Categoria (
    Cod_Barra VARCHAR(50),
    Identificador VARCHAR(50),
    Nombre VARCHAR(50) NOT NULL,
    CONSTRAINT pk_categoria PRIMARY KEY (Cod_Barra, Identificador),
    CONSTRAINT fk_categoria_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Inventario (
    Cod_Barra VARCHAR(50),
    Fecha_Actu DATE,
    Cantidad INT NOT NULL CHECK (Cantidad >= 0),
    CONSTRAINT pk_inventario PRIMARY KEY (Cod_Barra, Fecha_Actu),
    CONSTRAINT fk_inventario_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Surtir (
    Cod_Barra VARCHAR(50),
    Identificador VARCHAR(20),
    CONSTRAINT pk_surtir PRIMARY KEY (Cod_Barra, Identificador),
    CONSTRAINT fk_surtir_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_surtir_proveedor FOREIGN KEY (Identificador)
        REFERENCES Proveedores (Identificador) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Venta (
    Ticket VARCHAR(20) PRIMARY KEY,
    Identificador_cliente VARCHAR(20) NOT NULL,
    Identificador_empleado VARCHAR(20) NOT NULL,
    Total DECIMAL(10,2) NOT NULL CHECK (Total >= 0),
    Dia INT NOT NULL,
    Mes INT NOT NULL,
    Anio INT NOT NULL,
    Empleadoventas VARCHAR(50),
    CONSTRAINT fk_venta_cliente FOREIGN KEY (Identificador_cliente)
        REFERENCES Cliente (Identificador) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_venta_empleado FOREIGN KEY (Identificador_empleado)
        REFERENCES Empleado (Identificador) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE Incluir (
    Ticket VARCHAR(20),
    Cod_Barra VARCHAR(50),
    CONSTRAINT pk_incluir PRIMARY KEY (Ticket, Cod_Barra),
    CONSTRAINT fk_incluir_venta FOREIGN KEY (Ticket)
        REFERENCES Venta (Ticket) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_incluir_producto FOREIGN KEY (Cod_Barra)
        REFERENCES Productos (Cod_Barra) ON DELETE RESTRICT ON UPDATE CASCADE
);
